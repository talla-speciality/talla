const test = require("node:test");
const assert = require("node:assert/strict");
const {
    createCoffeeSyncService,
    hasRevisionConflict,
    normalizeCoffeeChange
} = require("../modules/brewing/coffee-sync");

test("normalizes a valid coffee sync record", () => {
    const value = normalizeCoffeeChange({ entityType: "recipe", id: "550e8400-e29b-41d4-a716-446655440000", payload: { title: "V60" }, baseRevision: 2 });
    assert.equal(value.entityType, "recipe");
    assert.equal(value.baseRevision, 2);
});

test("accepts the phase two coffee memory records", () => {
    const id = "550e8400-e29b-41d4-a716-446655440000";
    for (const entityType of ["waterProfile", "temperaturePreset", "doseUsage", "favorite", "savedCart", "activeCart"]) {
        assert.equal(normalizeCoffeeChange({ entityType, id, payload: {}, baseRevision: 0 })?.entityType, entityType);
    }
});

test("accepts espresso sessions and telemetry samples", () => {
    const id = "550e8400-e29b-41d4-a716-446655440000";
    for (const entityType of ["brewSession", "sample"]) {
        assert.equal(normalizeCoffeeChange({ entityType, id, payload: { sessionID: id }, baseRevision: 0 })?.entityType, entityType);
    }
});

test("rejects unknown models and malformed IDs", () => {
    assert.equal(normalizeCoffeeChange({ entityType: "order", id: "nope", payload: {} }), null);
});

test("detects stale edits but permits initial inserts", () => {
    assert.equal(hasRevisionConflict(null, 0), false);
    assert.equal(hasRevisionConflict(4, 3), true);
    assert.equal(hasRevisionConflict(4, 4), false);
});

function syncHarness(entityType, payload, deletedAt = null) {
    const row = {
        entity_type: entityType, record_id: "550e8400-e29b-41d4-a716-446655440000",
        payload, revision: 4, updated_at: new Date("2026-12-13T10:00:00Z"),
        deleted_at: deletedAt, sync_cursor: 9
    };
    const writes = [];
    const statements = [];
    const client = {
        async query(sql, values) {
            statements.push(sql);
            if (sql.includes("FOR UPDATE")) return { rows: [{ ...row }] };
            if (sql.includes("INSERT INTO coffee_records")) {
                writes.push(values);
                row.payload = JSON.parse(values[3]);
                row.deleted_at = values[4];
                row.revision += 1;
                row.sync_cursor += 1;
            }
            if (sql.includes("sync_cursor>$2")) return { rows: [{ ...row }] };
            return { rows: [] };
        },
        release() {}
    };
    const sync = createCoffeeSyncService({ async connect() { return client; } });
    return {
        writes, statements,
        send(change) { return sync("coffee@example.com", "device", "0", [{ entityType, id: row.record_id, baseRevision: 2, ...change }]); }
    };
}

test("offline deletion wins a stale revision and cannot be undone by an old device", async () => {
    const harness = syncHarness("recipe", { title: "Old recipe" });
    const deletedAt = "2026-12-13T11:00:00Z";
    const deleted = await harness.send({ payload: {}, deletedAt });
    assert.deepEqual(deleted.conflicts, []);
    assert.ok(deleted.records[0].deletedAt);
    const stale = await harness.send({ payload: { title: "Old recipe" } });
    assert.deepEqual(stale.conflicts, []);
    assert.ok(stale.records[0].deletedAt);
    assert.equal(harness.writes.length, 1);
    assert.ok(harness.statements[1].includes("pg_advisory_xact_lock"));
});

test("replayed identical content is acknowledged without a conflict or new revision", async () => {
    const harness = syncHarness("recipe", { title: "Saved recipe" });
    const result = await harness.send({ payload: { title: "Saved recipe" } });
    assert.deepEqual(result.conflicts, []);
    assert.equal(result.records[0].revision, 4);
    assert.equal(harness.writes.length, 0);
});

test("bag conflicts automatically keep the newer edit including an intentionally empty bag", async () => {
    const harness = syncHarness("activeCart", { items: [{ quantity: 2 }], updatedAt: "2026-12-13T10:00:00Z" });
    const newer = await harness.send({ payload: { items: [], updatedAt: "2026-12-13T11:00:00Z" } });
    assert.deepEqual(newer.conflicts, []);
    assert.deepEqual(newer.records[0].payload.items, []);
    const older = await harness.send({ payload: { items: [{ quantity: 2 }], updatedAt: "2026-12-13T09:00:00Z" } });
    assert.deepEqual(older.conflicts, []);
    assert.deepEqual(older.records[0].payload.items, []);
    assert.equal(harness.writes.length, 1);
});

test("journal deletion removes the legacy copy inside the same transaction", async () => {
    const harness = syncHarness("brewSession", { title: "Test brew" });
    await harness.send({ payload: {}, deletedAt: "2026-12-13T11:00:00Z" });
    const deleteIndex = harness.statements.findIndex((sql) => sql.includes("DELETE FROM brew_journal_entries"));
    assert.ok(deleteIndex > 0);
    assert.ok(deleteIndex < harness.statements.indexOf("COMMIT"));
});

test("sync service preserves the server record when revisions conflict", async () => {
    const serverRow = {
        entity_type: "recipe",
        record_id: "550e8400-e29b-41d4-a716-446655440000",
        payload: { title: "Server recipe" },
        revision: 4,
        updated_at: new Date("2026-09-05T10:00:00.000Z"),
        deleted_at: null,
        sync_cursor: 9
    };
    const statements = [];
    const client = {
        async query(sql) {
            statements.push(sql);
            if (sql.includes("FOR UPDATE")) return { rows: [serverRow] };
            if (sql.includes("sync_cursor>$2")) return { rows: [] };
            return { rows: [] };
        },
        release() {}
    };
    const synchronize = createCoffeeSyncService({ async connect() { return client; } });

    const result = await synchronize("coffee@example.com", "device-1", "9", [{
        entityType: "recipe",
        id: serverRow.record_id,
        payload: { title: "Offline edit" },
        baseRevision: 3
    }]);

    assert.deepEqual(result.conflicts, [{ entityType: "recipe", id: serverRow.record_id, serverRevision: 4 }]);
    assert.equal(result.records[0].payload.title, "Server recipe");
    assert.equal(statements.some((sql) => sql.includes("INSERT INTO coffee_records")), false);
    assert.equal(statements.at(-1), "COMMIT");
});
