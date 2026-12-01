const assert = require("node:assert/strict");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const test = require("node:test");

process.env.DATA_DIRECTORY = fs.mkdtempSync(path.join(os.tmpdir(), "talla-loyalty-reward-tiers-test-"));
delete process.env.DATABASE_URL;

const { defaultAppSettings, tierMeetsMinimum } = require("../server");

test("default rewards have explicit minimum membership tiers", () => {
    const rewards = defaultAppSettings().loyalty.rewards;
    assert.equal(rewards.find((reward) => reward.reward === "Free Drink").minimumTier, "Bronze");
    assert.equal(rewards.find((reward) => reward.reward === "Pastry Pairing").minimumTier, "Silver");
    assert.equal(rewards.find((reward) => reward.reward === "Coffee Bag Credit").minimumTier, "Gold");
});

test("reward tier gates reject Silver and Gold customers below the required tier", () => {
    assert.equal(tierMeetsMinimum("Bronze", "Silver"), false);
    assert.equal(tierMeetsMinimum("Silver", "Gold"), false);
    assert.equal(tierMeetsMinimum("Silver", "Silver"), true);
    assert.equal(tierMeetsMinimum("Gold", "Silver"), true);
    assert.equal(tierMeetsMinimum("Reserve", "Gold"), true);
});
