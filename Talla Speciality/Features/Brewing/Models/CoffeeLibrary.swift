import SwiftData
import SwiftUI

struct BrewCurvePoint: Identifiable, Codable, Equatable {
    let id: UUID
    let seconds: Double
    let weightGrams: Double
    let flowGramsPerSecond: Double?
}

struct BrewMeasurementRecommendation: Codable, Equatable {
    let title: String
    let detail: String
    let confidence: Double
}

struct BrewCoachNextAction: Identifiable, Equatable {
    enum Kind: String, Codable {
        case adjust
        case saveHouseRecipe
        case exploreNextCoffee
    }

    let id: String
    let kind: Kind
    let title: String
    let detail: String
    let systemImage: String
    let suggestedGrind: String?
    let suggestedTemperatureC: Int?
    let suggestedRatio: Double?
    let recommendation: String?
}

struct BrewCoachState: Equatable {
    let nextAction: BrewCoachNextAction?
    let greatBrewCount: Int
    let latestTitle: String?
}

struct BrewCoachAttempt: Equatable {
    let doseGrams: Double?
    let waterGrams: Double?
    let durationSeconds: Int?
    let rating: Int?
}

struct BrewCoachComparison: Equatable {
    let title: String
    let method: String
    let previous: BrewCoachAttempt
    let latest: BrewCoachAttempt
}

struct ShareableBrewCard: Codable, Equatable {
    let title: String
    let method: String
    let doseGrams: Double?
    let finalWeightGrams: Double?
    let durationSeconds: Double?
    let curve: [BrewCurvePoint]
    let isReference: Bool

    var payload: Data? { try? JSONEncoder().encode(self) }
}

struct BrewTelemetryChart: View {
    let samples: [CoffeeSampleInput]
    var accent: Color = .orange
    var targets: [BrewTargetPoint] = []

    var body: some View {
        GeometryReader { proxy in
            let weights = samples.filter { $0.kind == .weight && $0.value.isFinite && $0.value >= 0 }
                .sorted { $0.elapsedMilliseconds < $1.elapsedMilliseconds }
            let validTargets = targets.filter { $0.seconds >= 0 && $0.weightGrams.isFinite && $0.weightGrams >= 0 }
                .sorted { $0.seconds < $1.seconds }
            let maxWeight = max(weights.map(\.value).max() ?? 0, validTargets.map(\.weightGrams).max() ?? 0, 1)
            let maxTime = max(Double(weights.last?.elapsedMilliseconds ?? 0) / 1000, validTargets.last?.seconds ?? 0, 1)
            Canvas { context, size in
                if validTargets.count > 1 {
                    var targetPath = Path()
                    for (index, point) in validTargets.enumerated() {
                        let x = CGFloat(point.seconds / maxTime) * size.width
                        let y = size.height - CGFloat(point.weightGrams / maxWeight) * (size.height - 8) - 4
                        if index == 0 { targetPath.move(to: CGPoint(x: x, y: y)) } else { targetPath.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    context.stroke(targetPath, with: .color(.secondary.opacity(0.75)), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                }
                if weights.count > 1 {
                    var path = Path()
                    for (index, point) in weights.enumerated() {
                        let x = CGFloat((Double(point.elapsedMilliseconds) / 1000) / maxTime) * size.width
                        let y = size.height - CGFloat(point.value / maxWeight) * (size.height - 8) - 4
                        if index == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    context.stroke(path, with: .color(accent), lineWidth: 2.5)
                }
            }
            .overlay(alignment: .topLeading) {
                Text(validTargets.count > 1
                     ? AppLocalization.text("brew_chart_measured_target", fallback: "MEASURED · TARGET")
                     : AppLocalization.text("brew_chart_weight_curve", fallback: "WEIGHT CURVE"))
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .padding(7)
            }
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(.quaternary))
            .accessibilityLabel(validTargets.count > 1
                                ? AppLocalization.text("brew_chart_accessibility_target", fallback: "Measured weight and target pours")
                                : AppLocalization.text("brew_chart_accessibility_weight", fallback: "Measured weight"))
        }
    }
}

struct BrewTargetPoint {
    let seconds: Double
    let weightGrams: Double
}

struct BrewShareCardView: View {
    let title: String
    let method: String
    let finalWeight: Double?
    let duration: Double

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "drop.fill")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(TallaTheme.Colors.brand)
                .frame(width: 48, height: 48)
                .background(TallaTheme.Colors.brand.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(method).font(.subheadline).foregroundStyle(.secondary)
                Text("\(finalWeight.map { String(format: "%.1f g", $0) } ?? "—")  ·  \(Int(duration.rounded())) s")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            Spacer()
            Text("Measured brew").font(.caption2.weight(.semibold)).foregroundStyle(TallaTheme.Colors.brand)
        }
        .padding(14)
        .background(TallaTheme.Colors.brand.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(TallaTheme.Colors.brand.opacity(0.25)))
    }
}

enum BrewReferenceStore {
    private static let key = "talla.brewing.referenceCurve.v1"
    private static let scopeKey = "talla.brewing.referenceCurveScope.v1"

    static func save(_ samples: [CoffeeSampleInput], for scope: String) {
        UserDefaults.standard.set(try? JSONEncoder().encode(samples), forKey: key)
        UserDefaults.standard.set(scope, forKey: scopeKey)
    }

    static func load(for scope: String) -> [CoffeeSampleInput] {
        guard UserDefaults.standard.string(forKey: scopeKey) == scope,
              let data = UserDefaults.standard.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([CoffeeSampleInput].self, from: data)) ?? []
    }
}

struct BrewTelemetryComparisonChart: View {
    let reference: [CoffeeSampleInput]
    let attempt: [CoffeeSampleInput]

    var body: some View {
        GeometryReader { proxy in
            let allWeights = (reference + attempt).filter { $0.kind == .weight && $0.value.isFinite && $0.value >= 0 }
            let maxWeight = max(allWeights.map(\.value).max() ?? 0, 1)
            let maxTime = max(Double(allWeights.map(\.elapsedMilliseconds).max() ?? 0), 1)
            Canvas { context, size in
                draw(reference, color: .gray, maxWeight: maxWeight, maxTime: maxTime, context: &context, size: size)
                draw(attempt, color: .orange, maxWeight: maxWeight, maxTime: maxTime, context: &context, size: size)
            }
            .overlay(alignment: .topLeading) {
                HStack(spacing: 10) {
                    Label("Best", systemImage: "circle.fill").foregroundStyle(TallaTheme.Colors.ink)
                    Label("This brew", systemImage: "circle.fill").foregroundStyle(TallaTheme.Colors.brand)
                }
                .font(.caption2)
                .padding(6)
                .background(.thinMaterial, in: Capsule())
            }
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(.quaternary))
        }
    }

    private func draw(_ values: [CoffeeSampleInput], color: Color, maxWeight: Double, maxTime: Double, context: inout GraphicsContext, size: CGSize) {
        let weights = values.filter { $0.kind == .weight && $0.value.isFinite && $0.value >= 0 }
            .sorted { $0.elapsedMilliseconds < $1.elapsedMilliseconds }
        guard weights.count > 1 else { return }
        var path = Path()
        for (index, point) in weights.enumerated() {
            let x = CGFloat(Double(point.elapsedMilliseconds) / maxTime) * size.width
            let y = size.height - CGFloat(point.value / maxWeight) * (size.height - 8) - 4
            if index == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        context.stroke(path, with: .color(color), lineWidth: 2)
    }
}

struct CoffeeInventoryRecord: Identifiable {
    let id: UUID
    let lotID: UUID?
    let productName: String
    let roaster: String
    let origin: String
    let region: String
    let variety: String
    let process: String
    let roastLevel: String
    let tastingNotes: String
    let roastDate: Date?
    let initialQuantityGrams: Double
    let remainingQuantityGrams: Double
    let openedAt: Date?
    let usedQuantityGrams: Double

    func estimatedBrews(doseGrams: Double = 18) -> Int {
        guard doseGrams > 0 else { return 0 }
        return max(0, Int((remainingQuantityGrams / doseGrams).rounded(.down)))
    }
}

enum CoffeeDoseEstimator {
    /// Uses recent recorded doses while keeping a sensible default for new users
    /// or histories that contain malformed/imported values.
    static func averageDoseGrams(_ doses: [Double], fallback: Double = 18) -> Double {
        let valid = doses.filter { $0.isFinite && $0 >= 5 && $0 <= 100 }
        guard !valid.isEmpty else { return fallback }
        return valid.reduce(0, +) / Double(valid.count)
    }
}

struct CoffeeRoastAgeGuidance: Equatable {
    enum Status: Equatable { case unknown, withinPreference, review }

    let status: Status
    let daysSinceRoast: Int?
    let preferredDays: Int

    static let availablePreferences = [7, 14, 21, 30, 45]

    static func evaluate(roastDate: Date?, preferredDays: Int, now: Date = .now, calendar: Calendar = .current) -> Self {
        let preference = availablePreferences.contains(preferredDays) ? preferredDays : 21
        guard let roastDate,
              let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: roastDate), to: calendar.startOfDay(for: now)).day,
              days >= 0 else {
            return Self(status: .unknown, daysSinceRoast: nil, preferredDays: preference)
        }
        return Self(status: days >= preference ? .review : .withinPreference,
                    daysSinceRoast: days, preferredDays: preference)
    }
}

struct CoffeeEquipmentRecord: Identifiable {
    let id: UUID
    let kind: EquipmentKind
    let name: String
    let manufacturer: String
    let model: String
    let burrSet: String
}

struct CoffeeCalibrationRecord: Identifiable {
    let id: UUID
    let equipmentID: UUID
    let setting: String
    let measuredValue: Double?
    let unit: String
    let notes: String
}

struct CoffeeMaintenanceRecord: Identifiable {
    let id: UUID
    let equipmentID: UUID
    let kind: String
    let performedAt: Date?
    let notes: String
}

struct MaintenanceScheduleRecord: Codable, Identifiable, Hashable {
    let id: UUID
    let equipmentID: UUID
    let task: String
    let dueAt: Date
}

enum MaintenanceScheduleStore {
    private static let key = "talla.maintenance.schedules.v1"

    static func load() -> [MaintenanceScheduleRecord] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let records = try? JSONDecoder().decode([MaintenanceScheduleRecord].self, from: data) else { return [] }
        return records.sorted { $0.dueAt < $1.dueAt }
    }

    static func save(_ records: [MaintenanceScheduleRecord]) {
        UserDefaults.standard.set(try? JSONEncoder().encode(records), forKey: key)
    }
}

struct CoffeeDataConflict: Identifiable {
    let entityType: String
    let recordID: UUID
    let localPayload: Data
    let serverPayload: Data

    var id: String { "\(entityType):\(recordID.uuidString.lowercased())" }
}

extension CoffeeDataStore {
    func averageBrewDoseGrams(fallback: Double = 18, limit: Int = 12) -> Double {
        let doses = legacyObjects(entityType: "brewSession")
            .prefix(max(0, limit))
            .compactMap { ($0["coffeeGrams"] as? NSNumber)?.doubleValue }
        return CoffeeDoseEstimator.averageDoseGrams(doses, fallback: fallback)
    }

    func equipmentRecords() -> [CoffeeEquipmentRecord] {
        legacyObjects(entityType: "equipment").compactMap { row in
            guard let id = (row["id"] as? String).flatMap(UUID.init(uuidString:)),
                  let kind = (row["kind"] as? String).flatMap(EquipmentKind.init(rawValue:)) else { return nil }
            return CoffeeEquipmentRecord(
                id: id, kind: kind, name: row["name"] as? String ?? AppLocalization.text("library_equipment", fallback: "Equipment"),
                manufacturer: row["manufacturer"] as? String ?? "", model: row["model"] as? String ?? "",
                burrSet: row["burrSet"] as? String ?? ""
            )
        }
    }

    func calibrationRecords() -> [CoffeeCalibrationRecord] {
        legacyObjects(entityType: "calibration").compactMap { row in
            guard let id = (row["id"] as? String).flatMap(UUID.init(uuidString:)),
                  let equipmentID = (row["equipmentID"] as? String).flatMap(UUID.init(uuidString:)) else { return nil }
            return CoffeeCalibrationRecord(
                id: id, equipmentID: equipmentID, setting: row["setting"] as? String ?? "",
                measuredValue: (row["measuredValue"] as? NSNumber)?.doubleValue,
                unit: row["unit"] as? String ?? "", notes: row["notes"] as? String ?? ""
            )
        }
    }

    func maintenanceRecords() -> [CoffeeMaintenanceRecord] {
        legacyObjects(entityType: "maintenance").compactMap { row in
            guard let id = (row["id"] as? String).flatMap(UUID.init(uuidString:)),
                  let equipmentID = (row["equipmentID"] as? String).flatMap(UUID.init(uuidString:)) else { return nil }
            return CoffeeMaintenanceRecord(
                id: id, equipmentID: equipmentID, kind: row["kind"] as? String ?? AppLocalization.text("library_maintenance", fallback: "Maintenance"),
                performedAt: (row["performedAt"] as? String).flatMap(Self.coffeeISO.date(from:)),
                notes: row["notes"] as? String ?? ""
            )
        }
    }

    func saveEquipment(recordID: UUID? = nil, kind: EquipmentKind, name: String, manufacturer: String, model: String, burrSet: String = "", ownerID: String? = nil) throws {
        let id = recordID ?? UUID()
        if let recordID {
            let descriptor = FetchDescriptor<CoffeeEquipment>(predicate: #Predicate { $0.id == recordID })
            if let equipment = try container.mainContext.fetch(descriptor).first {
                equipment.kindRaw = kind.rawValue; equipment.name = name; equipment.manufacturer = manufacturer; equipment.model = model
                equipment.updatedAt = .now; equipment.syncStateRaw = CoffeeSyncState.dirty.rawValue
            }
        } else {
            container.mainContext.insert(CoffeeEquipment(id: id, kind: kind, name: name, manufacturer: manufacturer, model: model, ownerID: ownerID))
        }
        try saveEnvelope(entityType: "equipment", id: id, jsonObject: [
            "id": id.uuidString, "kind": kind.rawValue, "name": name,
            "manufacturer": manufacturer, "model": model, "burrSet": burrSet
        ])
        try container.mainContext.save(); notifyCoffeeChange()
    }

    func saveCalibration(recordID: UUID? = nil, equipmentID: UUID, setting: String, measuredValue: Double?, unit: String, notes: String, ownerID: String? = nil) throws {
        let calibration: EquipmentCalibration
        if let recordID, let existing = try container.mainContext.fetch(FetchDescriptor<EquipmentCalibration>(predicate: #Predicate { $0.id == recordID })).first {
            calibration = existing
            calibration.equipmentID = equipmentID; calibration.setting = setting; calibration.measuredValue = measuredValue
            calibration.unit = unit; calibration.notes = notes; calibration.updatedAt = .now; calibration.syncStateRaw = CoffeeSyncState.dirty.rawValue
        } else {
            calibration = EquipmentCalibration(id: recordID ?? UUID(), equipmentID: equipmentID, setting: setting, measuredValue: measuredValue, unit: unit, notes: notes, ownerID: ownerID)
            container.mainContext.insert(calibration)
        }
        try saveEnvelope(entityType: "calibration", id: calibration.id, jsonObject: [
            "id": calibration.id.uuidString, "equipmentID": equipmentID.uuidString, "setting": setting,
            "measuredValue": measuredValue.map { $0 as Any } ?? NSNull(), "unit": unit, "notes": notes
        ])
        try container.mainContext.save(); notifyCoffeeChange()
    }

    func deleteCoffeeRecord(entityType: String, id: UUID) throws {
        try tombstone(entityType: entityType, id: id)
    }

    func inventory() -> [CoffeeInventoryRecord] {
        let lots = Dictionary(uniqueKeysWithValues: legacyObjects(entityType: "coffeeLot").compactMap { row -> (String, [String: Any])? in
            guard let id = row["id"] as? String else { return nil }
            return (id.lowercased(), row)
        })
        return legacyObjects(entityType: "purchasedCoffee").compactMap { row in
            guard let id = (row["id"] as? String).flatMap(UUID.init(uuidString:)) else { return nil }
            let lotID = (row["lotID"] as? String).flatMap(UUID.init(uuidString:))
            let lot = lotID.flatMap { lots[$0.uuidString.lowercased()] }
            let productName = ((row["productName"] as? String) ?? (lot?["name"] as? String))?.trimmingCharacters(in: .whitespacesAndNewlines)
            let initialQuantity = (row["initialQuantityGrams"] as? NSNumber)?.doubleValue ?? 0
            // Old imports could leave placeholder purchases with no name or zero weight.
            // Keep those records in storage for sync compatibility, but do not surface them
            // as real inventory cards.
            guard let productName, !productName.isEmpty, initialQuantity.isFinite, initialQuantity > 0 else { return nil }
            return CoffeeInventoryRecord(
                id: id,
                lotID: lotID,
                productName: productName,
                roaster: lot?["roaster"] as? String ?? "",
                origin: lot?["origin"] as? String ?? "",
                region: lot?["region"] as? String ?? lot?["producer"] as? String ?? "",
                variety: lot?["variety"] as? String ?? "",
                process: lot?["process"] as? String ?? "",
                roastLevel: lot?["roastLevel"] as? String ?? "",
                tastingNotes: lot?["tastingNotes"] as? String ?? lot?["notes"] as? String ?? "",
                roastDate: (row["roastDate"] as? String).flatMap(Self.coffeeISO.date(from:)),
                initialQuantityGrams: initialQuantity,
                remainingQuantityGrams: (row["remainingQuantityGrams"] as? NSNumber)?.doubleValue ?? 0
                ,openedAt: (row["openedAt"] as? String).flatMap(Self.coffeeISO.date(from:)),
                usedQuantityGrams: usedGrams(id)
            )
        }
    }

    @discardableResult
    func addPurchasedCoffee(
        name: String,
        roaster: String,
        origin: String = "",
        region: String = "",
        variety: String = "",
        process: String = "",
        roastLevel: String = "",
        tastingNotes: String = "",
        roastDate: Date?,
        quantityGrams: Double,
        ownerID: String? = nil
    ) throws -> UUID {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              quantityGrams.isFinite, quantityGrams > 0 else {
            throw CoffeeDataError.invalidResponse
        }
        let lot = CoffeeLot(
            name: name, roaster: roaster, origin: origin.nilIfBlank,
            producer: region.nilIfBlank, variety: variety.nilIfBlank,
            process: process.nilIfBlank, roastLevel: roastLevel.nilIfBlank,
            notes: tastingNotes.nilIfBlank, ownerID: ownerID
        )
        let purchase = PurchasedCoffee(
            lotID: lot.id,
            productName: name,
            roastDate: roastDate,
            purchasedAt: .now,
            initialQuantityGrams: quantityGrams,
            remainingQuantityGrams: quantityGrams,
            ownerID: ownerID
        )
        container.mainContext.insert(lot)
        container.mainContext.insert(purchase)
        try saveEnvelope(entityType: "coffeeLot", id: lot.id, jsonObject: [
            "id": lot.id.uuidString,
            "name": name,
            "roaster": roaster,
            "origin": origin,
            "region": region,
            "variety": variety,
            "process": process,
            "roastLevel": roastLevel,
            "tastingNotes": tastingNotes
        ])
        try saveEnvelope(entityType: "purchasedCoffee", id: purchase.id, jsonObject: [
            "id": purchase.id.uuidString,
            "lotID": lot.id.uuidString,
            "productName": name,
            "roastDate": roastDate.map { Self.coffeeISO.string(from: $0) as Any } ?? NSNull(),
            "purchasedAt": Self.coffeeISO.string(from: .now),
            "initialQuantityGrams": quantityGrams,
            "remainingQuantityGrams": quantityGrams
        ])
        try container.mainContext.save()
        notifyCoffeeChange()
        return purchase.id
    }

    func updateRemainingQuantity(recordID: UUID, remainingGrams: Double, persist: Bool = true) throws {
        guard remainingGrams.isFinite else { throw CoffeeDataError.invalidResponse }
        guard let row = legacyObjects(entityType: "purchasedCoffee").first(where: { ($0["id"] as? String)?.lowercased() == recordID.uuidString.lowercased() }) else { throw CoffeeDataError.invalidResponse }
        var updated = row
        updated["remainingQuantityGrams"] = max(remainingGrams, 0)
        try saveEnvelope(entityType: "purchasedCoffee", id: recordID, jsonObject: updated)
        let descriptor = FetchDescriptor<PurchasedCoffee>(predicate: #Predicate { $0.id == recordID })
        if let model = try container.mainContext.fetch(descriptor).first {
            model.remainingQuantityGrams = max(remainingGrams, 0)
            model.updatedAt = .now
            model.syncStateRaw = CoffeeSyncState.dirty.rawValue
        }
        if persist {
            try container.mainContext.save()
            notifyCoffeeChange()
        }
    }

    func updateRoastDate(recordID: UUID, roastDate: Date?) throws {
        guard var row = legacyObjects(entityType: "purchasedCoffee").first(where: { ($0["id"] as? String)?.lowercased() == recordID.uuidString.lowercased() }) else { return }
        row["roastDate"] = roastDate.map { Self.coffeeISO.string(from: $0) as Any } ?? NSNull()
        try saveEnvelope(entityType: "purchasedCoffee", id: recordID, jsonObject: row)
        try container.mainContext.save()
        notifyCoffeeChange()
    }

    func recordMaintenance(recordID: UUID? = nil, equipmentID: UUID, kind: String, notes: String, ownerID: String? = nil) throws {
        let event: MaintenanceEvent
        if let recordID, let existing = try container.mainContext.fetch(FetchDescriptor<MaintenanceEvent>(predicate: #Predicate { $0.id == recordID })).first {
            event = existing
            event.equipmentID = equipmentID; event.kind = kind; event.notes = notes; event.updatedAt = .now; event.syncStateRaw = CoffeeSyncState.dirty.rawValue
        } else {
            event = MaintenanceEvent(id: recordID ?? UUID(), equipmentID: equipmentID, kind: kind, notes: notes, ownerID: ownerID)
            container.mainContext.insert(event)
        }
        try saveEnvelope(entityType: "maintenance", id: event.id, jsonObject: [
            "id": event.id.uuidString,
            "equipmentID": equipmentID.uuidString,
            "kind": kind,
            "performedAt": Self.coffeeISO.string(from: event.performedAt),
            "notes": notes
        ])
        try container.mainContext.save()
        notifyCoffeeChange()
    }

    func recordCompletedBrew(
        id: UUID,
        title: String,
        method: String,
        coffeeGrams: Double?,
        waterGrams: Double?,
        durationSeconds: Int?,
        rating: Int,
        notes: String,
        feedbackTags: [String] = [],
        purchasedCoffeeID: UUID? = nil,
        ownerID: String? = nil,
        samples: [CoffeeSampleInput] = []
    ) throws {
        // Completion can be retried after an interrupted sync or UI transition.
        // The brew ID is the idempotency key for the session, taste feedback,
        // samples, and dose usage; never insert or deduct twice for one brew.
        let normalizedID = id.uuidString.lowercased()
        guard !legacyObjects(entityType: "brewSession").contains(where: {
            (($0["id"] as? String)?.lowercased() ?? "") == normalizedID
        }) else { return }

        let kind: BrewSessionKind = method.localizedCaseInsensitiveContains("espresso") ? .espresso : .filter
        let startedAt = Date().addingTimeInterval(-Double(durationSeconds ?? 0))
        let activePurchase = activePurchase(requestedID: purchasedCoffeeID)
        let isReference = UserDefaults.standard.bool(forKey: "talla.brewing.referencePending.v1")
        let session = CoffeeBrewSession(
            id: id,
            kind: kind,
            purchasedCoffeeID: activePurchase?.id,
            startedAt: startedAt,
            endedAt: .now,
            doseGrams: coffeeGrams,
            yieldGrams: kind == .espresso ? waterGrams : nil,
            waterGrams: kind == .filter ? waterGrams : nil,
            notes: title,
            isReference: isReference,
            referenceLabel: isReference ? "Best measured brew" : nil,
            ownerID: ownerID
        )
        let encodedTags = (try? JSONEncoder().encode(feedbackTags))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        let feedback = CoffeeTasteFeedback(id: id, sessionID: id, rating: rating, tagsJSON: encodedTags, notes: notes, ownerID: ownerID)
        container.mainContext.insert(session)
        container.mainContext.insert(feedback)
        try saveEnvelope(entityType: "brewSession", id: id, jsonObject: [
            "id": id.uuidString, "title": title, "method": method,
            "coffeeGrams": coffeeGrams.map { $0 as Any } ?? NSNull(),
            "waterGrams": waterGrams.map { $0 as Any } ?? NSNull(),
            "brewTimeSeconds": durationSeconds.map { $0 as Any } ?? NSNull(),
            "isReference": isReference, "referenceLabel": session.referenceLabel ?? NSNull()
        ])
        try saveEnvelope(entityType: "tasteFeedback", id: id, jsonObject: [
            "id": id.uuidString, "sessionID": id.uuidString, "rating": rating, "tags": feedbackTags, "notes": notes
        ])
        var capturedSamples = samples.filter { $0.value.isFinite }
        if let waterGrams, !capturedSamples.contains(where: { $0.kind == .weight }) {
            capturedSamples.append(CoffeeSampleInput(
                kind: .weight,
                elapsedMilliseconds: max(durationSeconds ?? 0, 0) * 1_000,
                value: waterGrams,
                unit: "g"
            ))
        }
        for captured in capturedSamples {
            let sample = BrewSample(sessionID: id, kind: captured.kind, elapsedMilliseconds: captured.elapsedMilliseconds, value: captured.value, unit: captured.unit, ownerID: ownerID)
            container.mainContext.insert(sample)
            try saveEnvelope(entityType: "sample", id: sample.id, jsonObject: [
                "id": sample.id.uuidString,
                "sessionID": id.uuidString,
                "kind": captured.kind.rawValue,
                "elapsedMilliseconds": sample.elapsedMilliseconds,
                "value": captured.value,
                "unit": captured.unit
            ])
        }
        if let purchase = activePurchase, let coffeeGrams, coffeeGrams.isFinite, coffeeGrams > 0 {
            let consumed = min(coffeeGrams, purchase.remainingQuantityGrams)
            try consumeDose(sessionID: id, purchase: purchase, grams: consumed)
        }
        try container.mainContext.save()
        UserDefaults.standard.set(false, forKey: "talla.brewing.referencePending.v1")
        notifyCoffeeChange()
    }

    func consumeCoffeeForBrew(sessionID: UUID, purchasedCoffeeID: UUID?, grams: Double) throws {
        guard grams.isFinite, grams > 0, let purchase = activePurchase(requestedID: purchasedCoffeeID) else { return }
        let consumed = min(grams, purchase.remainingQuantityGrams)
        try consumeDose(sessionID: sessionID, purchase: purchase, grams: consumed)
    }

    func latestDoseUsage(for purchaseID: UUID) -> DoseUsageRecord? {
        records(DoseUsageRecord.self, entity: "doseUsage")
            .first { $0.purchasedCoffeeID == purchaseID && $0.grams.isFinite && $0.grams > 0 }
    }

    func undoDoseUsage(sessionID: UUID) throws {
        guard let usage = records(DoseUsageRecord.self, entity: "doseUsage").first(where: { $0.id == sessionID }) else { return }
        guard let purchase = inventory().first(where: { $0.id == usage.purchasedCoffeeID }) else { throw CoffeeDataError.invalidResponse }
        let restored = min(purchase.initialQuantityGrams, purchase.remainingQuantityGrams + usage.grams)
        do {
            try saveEnvelope(entityType: "doseUsage", id: sessionID, jsonObject: [:], deletedAt: .now)
            try updateRemainingQuantity(recordID: purchase.id, remainingGrams: restored, persist: false)
            try container.mainContext.save()
            notifyCoffeeChange()
        } catch {
            container.mainContext.rollback()
            throw error
        }
    }

    private func consumeDose(sessionID: UUID, purchase: CoffeeInventoryRecord, grams: Double) throws {
        do {
            guard try recordDose(sessionID: sessionID, purchaseID: purchase.id, grams: grams) else { return }
            try updateRemainingQuantity(recordID: purchase.id, remainingGrams: purchase.remainingQuantityGrams - grams, persist: false)
            try container.mainContext.save()
            notifyCoffeeChange()
        } catch {
            container.mainContext.rollback()
            throw error
        }
    }

    private func activePurchase(requestedID: UUID?) -> CoffeeInventoryRecord? {
        let availablePurchases = inventory().filter { $0.remainingQuantityGrams > 0 }
        if let requestedID { return availablePurchases.first { $0.id == requestedID } }
        return availablePurchases.filter { $0.openedAt != nil }.sorted { $0.openedAt! > $1.openedAt! }.first
            ?? (availablePurchases.count == 1 ? availablePurchases.first : nil)
    }

    func pendingConflicts() -> [CoffeeDataConflict] {
        let descriptor = FetchDescriptor<CoffeeSyncEnvelope>(predicate: #Predicate { $0.conflictedPayload != nil })
        return ((try? container.mainContext.fetch(descriptor)) ?? []).compactMap { envelope in
            guard let local = envelope.conflictedPayload else { return nil }
            return CoffeeDataConflict(entityType: envelope.entityType, recordID: envelope.recordID, localPayload: local, serverPayload: envelope.payload)
        }
    }

    func resolveConflict(_ conflict: CoffeeDataConflict, keepLocal: Bool) throws {
        let compoundID = conflict.id
        let descriptor = FetchDescriptor<CoffeeSyncEnvelope>(predicate: #Predicate { $0.compoundID == compoundID })
        guard let envelope = try container.mainContext.fetch(descriptor).first else { return }
        if keepLocal {
            envelope.payload = conflict.localPayload
            envelope.updatedAt = .now
            envelope.dirty = true
        }
        envelope.conflictedPayload = nil
        try container.mainContext.save()
        notifyCoffeeChange()
    }

    static let coffeeISO: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
}

struct CoffeeLibraryView: View {
    @EnvironmentObject private var coffeeData: CoffeeDataStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var name = ""
    @State private var roaster = ""
    @State private var origin = ""
    @State private var region = ""
    @State private var variety = ""
    @State private var process = ""
    @State private var roastLevel = ""
    @State private var tastingNotes = ""
    @State private var quantity = "250"
    @State private var quickDose = "18"
    @State private var roastDate = Date()
    @State private var hasRoastDate = false
    @State private var equipmentID: UUID?
    @State private var equipmentKind = EquipmentKind.brewer
    @State private var equipmentName = ""
    @State private var equipmentManufacturer = ""
    @State private var equipmentModel = ""
    @State private var equipmentBurrSet = ""
    @State private var calibrationSetting = ""
    @State private var calibrationID: UUID?
    @State private var calibrationValue = ""
    @State private var calibrationUnit = ""
    @State private var calibrationNotes = ""
    @State private var maintenanceKind = "Cleaning"
    @State private var maintenanceNotes = ""
    @State private var maintenanceID: UUID?
    @State private var maintenanceSchedules: [MaintenanceScheduleRecord] = []
    @State private var maintenanceScheduleDate = Date().addingTimeInterval(7 * 24 * 60 * 60)
    @State private var maintenanceScheduleTask = "Cleaning"
    @State private var brewDayReminderDate = Date().addingTimeInterval(24 * 60 * 60)
    @AppStorage("talla.brewDayReminderAt.v1") private var brewDayReminderTimestamp = 0.0
    @AppStorage("talla.shelf.roastAgeReviewDays.v1") private var preferredRoastAgeDays = 21
    @AppStorage("talla.household.profile.name.v1") private var householdProfileName = ""
    @AppStorage("talla.household.profile.shared.v1") private var householdEquipmentIsShared = true
    @State private var editingLot: BeanLotRecord?
    @State private var errorMessage: String?
    @State private var isAddCoffeeExpanded = false
    @State private var isBeanLibraryExpanded = false
    @State private var expandedInventoryID: UUID?
    var brewCoffeeAction: ((CoffeeInventoryRecord) -> Void)? = nil
    var canReorderCoffee: ((BeanLotRecord) -> Bool)? = nil
    var reorderCoffeeAction: ((BeanLotRecord) -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Label("COFFEE MEMORY", systemImage: "bag.fill")
                    .font(TallaTheme.Fonts.eyebrow)
                    .tracking(1.8)
                    .foregroundStyle(TallaTheme.Colors.brand)
                Text(AppLocalization.text("coffee_inventory", fallback: "Coffee inventory"))
                    .font(TallaTheme.Page.heading)
                    .accessibilityAddTraits(.isHeader)
                Text("Keep your bags, equipment, and brew history ready in one place.")
                    .font(TallaTheme.Fonts.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            coffeeSyncStatusBanner

            addCoffeeSection

            inventorySection

            beanLibrarySection

            equipmentSection
            householdEquipmentSection
            maintenanceScheduleSection
            brewDayReminderSection
            calibrationSection
            maintenanceSection

            ForEach(coffeeData.pendingConflicts()) { conflict in
                VStack(alignment: .leading, spacing: 10) {
                    Text(AppLocalization.text("sync_conflict", fallback: "Sync conflict"))
                        .font(.headline)
                    Text(conflict.entityType).font(.caption)
                    HStack {
                        Button(AppLocalization.text("keep_server", fallback: "Keep server")) {
                            try? coffeeData.resolveConflict(conflict, keepLocal: false)
                        }
                        Button(AppLocalization.text("restore_local", fallback: "Restore local")) {
                            try? coffeeData.resolveConflict(conflict, keepLocal: true)
                        }
                    }
                }
                .padding(14)
                .background(TallaTheme.Colors.warning.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityIdentifier("coffee.sync.conflict")
            }

            if let errorMessage { Text(errorMessage).foregroundStyle(TallaTheme.Colors.destructive) }
        }
        .textFieldStyle(.talla)
        .groupBoxStyle(TallaCoffeeGroupBoxStyle())
        .tint(TallaTheme.Colors.brand)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear {
            equipmentID = equipmentID ?? coffeeData.equipmentRecords().first?.id
            maintenanceSchedules = MaintenanceScheduleStore.load()
            if brewDayReminderTimestamp > Date().timeIntervalSince1970 {
                brewDayReminderDate = Date(timeIntervalSince1970: brewDayReminderTimestamp)
            }
        }
        .sheet(item: $editingLot) { lot in
            CoffeeLotEditorView(lot: lot)
                .environmentObject(coffeeData)
        }
    }

    private var addCoffeeSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isAddCoffeeExpanded.toggle()
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: isAddCoffeeExpanded ? "minus" : "plus")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(TallaTheme.Colors.ink)
                        .frame(width: 32, height: 32)
                        .background(TallaTheme.Colors.brand.opacity(0.12), in: Circle())

                    VStack(alignment: .leading, spacing: 3) {
                        Text(AppLocalization.text("add_coffee", fallback: "Add coffee"))
                            .font(.headline)
                            .foregroundStyle(TallaTheme.Colors.ink)
                        Text(isAddCoffeeExpanded ? "Enter the details for a new bag." : "Add a bag to start tracking it.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()
                    Image(systemName: isAddCoffeeExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isAddCoffeeExpanded {
                VStack(spacing: 12) {
                    TextField(AppLocalization.text("coffee_name", fallback: "Coffee name"), text: $name)
                        .accessibilityIdentifier("coffee.inventory.name")
                    TextField(AppLocalization.text("roaster", fallback: "Roaster"), text: $roaster)
                    TextField(AppLocalization.text("origin", fallback: "Origin"), text: $origin)
                    TextField(AppLocalization.text("region", fallback: "Region or producer"), text: $region)
                    TextField(AppLocalization.text("variety", fallback: "Variety"), text: $variety)
                    TextField(AppLocalization.text("process", fallback: "Process"), text: $process)
                    TextField(AppLocalization.text("roast_level", fallback: "Roast level"), text: $roastLevel)
                    TextField(AppLocalization.text("tasting_notes", fallback: "Tasting notes"), text: $tastingNotes)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(AppLocalization.text("quantity_grams", fallback: "Quantity (g)"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                        TextField(AppLocalization.text("quantity_placeholder", fallback: "250"), text: $quantity)
                            .keyboardType(.decimalPad)
                    }
                    Toggle(AppLocalization.text("roast_date", fallback: "Roast date"), isOn: $hasRoastDate)
                    if hasRoastDate {
                        DatePicker("", selection: $roastDate, displayedComponents: .date)
                            .labelsHidden()
                    }
                    Button(AppLocalization.text("save", fallback: "Save"), action: addCoffee)
                        .buttonStyle(.tallaPrimary)
                        .accessibilityIdentifier("coffee.inventory.save")
                }
                .padding(.top, 16)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .tallaCard(cornerRadius: TallaTheme.Page.cardRadius)
    }

    private var beanLibrarySection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isBeanLibraryExpanded.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(AppLocalization.text("bean_library", fallback: "Bean library"))
                            .font(.headline)
                            .foregroundStyle(TallaTheme.Colors.ink)
                        Text("Saved coffee details and reorder options")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(coffeeData.beanLots().count)")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                    Image(systemName: isBeanLibraryExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isBeanLibraryExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(coffeeData.beanLots()) { lot in
                        HStack(alignment: .top, spacing: 10) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(lot.name).font(.headline)
                                if !lot.roaster.isEmpty { Text(lot.roaster).font(.subheadline) }
                                let details = [lot.origin, lot.region, lot.variety, lot.process, lot.roastLevel]
                                    .filter { !$0.isEmpty }.joined(separator: " · ")
                                if !details.isEmpty { Text(details).font(.caption) }
                                if !lot.tastingNotes.isEmpty { Text(lot.tastingNotes).font(.caption).foregroundStyle(.secondary) }
                            }
                            Spacer()
                            if let reorderCoffeeAction, canReorderCoffee?(lot) == true {
                                Button {
                                    reorderCoffeeAction(lot)
                                } label: {
                                    Label(AppLocalization.text("reorder", fallback: "Reorder"), systemImage: "arrow.clockwise")
                                }
                                .buttonStyle(.tallaPrimary)
                                .accessibilityIdentifier("coffee.library.reorder")
                            }
                            Button(AppLocalization.text("edit", fallback: "Edit")) { editingLot = lot }
                            Button(role: .destructive) { delete("coffeeLot", lot.id) } label: { Image(systemName: "trash") }
                        }
                    }
                    if coffeeData.beanLots().isEmpty {
                        ContentUnavailableView(
                            AppLocalization.text("empty_coffee_library", fallback: "Your coffee library is empty"),
                            systemImage: "books.vertical",
                            description: Text(AppLocalization.text("empty_coffee_library_detail", fallback: "Scan a bag or add a coffee above to start your library."))
                        )
                    }
                }
                .padding(.top, 16)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .tallaCard(cornerRadius: TallaTheme.Page.cardRadius)
    }

    private var coffeeCardColor: Color {
        colorScheme == .dark ? Color(hex: 0x17120D) : Color(hex: 0xFFFCF5)
    }

    private var inventorySection: some View {
        let bags = coffeeData.inventory()
        let remaining = bags.reduce(0) { $0 + $1.remainingQuantityGrams }
        return GroupBox {
            VStack(alignment: .leading, spacing: 12) {
                Picker(AppLocalization.text("shelf_roast_age_preference", fallback: "Review roast age after"), selection: $preferredRoastAgeDays) {
                    ForEach(CoffeeRoastAgeGuidance.availablePreferences, id: \.self) { days in
                        Text(String(format: AppLocalization.text("shelf_roast_age_days", fallback: "%d days"), days)).tag(days)
                    }
                }
                .pickerStyle(.menu)
                Text(AppLocalization.text("shelf_roast_age_note", fallback: "This is your reminder, not a freshness guarantee."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline) {
                    Text(AppLocalization.text("coffee_bags", fallback: "Coffee bags"))
                        .font(.headline)
                    Spacer()
                    Text("\(Int(remaining.rounded())) g left")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                if bags.isEmpty {
                    ContentUnavailableView(
                        AppLocalization.text("empty_coffee_inventory", fallback: "No coffee bags yet"),
                        systemImage: "bag.fill",
                        description: Text(AppLocalization.text("empty_coffee_inventory_detail", fallback: "Add a bag above to track roast dates, remaining coffee, and brews."))
                    )
                    .frame(maxWidth: .infinity)
                } else {
                    HStack(spacing: 10) {
                        TextField("Dose (g)", text: $quickDose)
                            .keyboardType(.decimalPad)
                        Text("Tap a bag below to deduct this dose without saving a journal entry.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(bags) { coffee in
                        coffeeInventoryCard(coffee)
                    }
                }
            }
            .padding(.top, 8)
        }
    }

    private func coffeeInventoryCard(_ coffee: CoffeeInventoryRecord) -> some View {
        let isExpanded = expandedInventoryID == coffee.id

        return VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    expandedInventoryID = isExpanded ? nil : coffee.id
                }
            } label: {
                HStack(alignment: .center, spacing: 12) {
                    coffeeBagIcon

                    VStack(alignment: .leading, spacing: 3) {
                        Text(coffee.productName).font(.headline)
                        if !coffee.roaster.isEmpty { Text(coffee.roaster).font(.subheadline) }
                        Text(isExpanded ? "Tap to collapse details" : "Tap to view bag details")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(Int(coffee.remainingQuantityGrams.rounded())) g")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(TallaTheme.Colors.brand)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(TallaTheme.Colors.brand.opacity(0.12), in: Capsule())
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            ProgressView(value: coffee.initialQuantityGrams > 0 ? coffee.remainingQuantityGrams / coffee.initialQuantityGrams : 0)
                .tint(TallaTheme.Colors.brand)
                .scaleEffect(x: 1, y: 1.15, anchor: .center)

            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    if let roastDate = coffee.roastDate {
                        let age = CoffeeRoastAgeGuidance.evaluate(roastDate: roastDate, preferredDays: preferredRoastAgeDays)
                        if let days = age.daysSinceRoast {
                            Text(String(format: AppLocalization.text("shelf_days_since_roast", fallback: "%d days since roast"), days))
                                .font(.caption)
                                .foregroundStyle(age.status == .review ? TallaTheme.Colors.warning : Color.secondary)
                        }
                        DatePicker(
                            "Roasted",
                            selection: Binding(
                                get: { roastDate },
                                set: { try? coffeeData.updateRoastDate(recordID: coffee.id, roastDate: $0) }
                            ),
                            displayedComponents: .date
                        )
                        .font(.caption)
                        Button(AppLocalization.text("remove_roast_date", fallback: "Remove roast date"), role: .destructive) {
                            try? coffeeData.updateRoastDate(recordID: coffee.id, roastDate: nil)
                        }
                        .font(.caption)
                    } else {
                        Button(AppLocalization.text("add_roast_date", fallback: "Add roast date")) {
                            try? coffeeData.updateRoastDate(recordID: coffee.id, roastDate: .now)
                        }
                        .buttonStyle(.borderless)
                    }
                    if let openedAt = coffee.openedAt {
                        Text("Opened \(openedAt.formatted(date: .abbreviated, time: .omitted))").font(.caption)
                    } else {
                        Button(AppLocalization.text("mark_opened_today", fallback: "Mark opened today")) { try? coffeeData.markOpened(coffee.id, date: .now) }
                            .buttonStyle(.borderless)
                    }
                    let averageDose = coffeeData.averageBrewDoseGrams()
                    Text("\(coffee.estimatedBrews(doseGrams: averageDose)) estimated brews at \(averageDose, specifier: "%.1f") g · \(coffee.usedQuantityGrams, specifier: "%.0f") g logged")
                        .font(.caption)
                    if let brewCoffeeAction {
                        Button {
                            brewCoffeeAction(coffee)
                        } label: {
                            Label(AppLocalization.text("brew_this_coffee", fallback: "Brew this coffee"), systemImage: "cup.and.saucer.fill")
                        }
                        .buttonStyle(.tallaPrimary)
                        .accessibilityIdentifier("coffee.inventory.brew")
                    }
                    if let grams = Double(quickDose), grams > 0, coffee.remainingQuantityGrams > 0 {
                        Button {
                            do {
                                try coffeeData.consumeCoffeeForBrew(sessionID: UUID(), purchasedCoffeeID: coffee.id, grams: grams)
                                errorMessage = nil
                            } catch {
                                errorMessage = error.localizedDescription
                            }
                        } label: {
                            Label("Deduct \(grams, specifier: "%.0f") g", systemImage: "minus.circle")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("coffee.inventory.deduct")
                    }
                    if let usage = coffeeData.latestDoseUsage(for: coffee.id) {
                        Button {
                            do {
                                try coffeeData.undoDoseUsage(sessionID: usage.id)
                                errorMessage = nil
                            } catch {
                                errorMessage = error.localizedDescription
                            }
                        } label: {
                            Label(
                                String(format: AppLocalization.text("coffee_undo_last_dose", fallback: "Undo last deduction (%.0f g)"), usage.grams),
                                systemImage: "arrow.uturn.backward"
                            )
                        }
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("coffee.inventory.undoDose")
                    }
                    Text("Original bag weight: \(coffee.initialQuantityGrams, specifier: "%.0f") g")
                        .font(.caption)
                    Stepper(
                        "\(Int(coffee.remainingQuantityGrams.rounded())) g remaining",
                        value: Binding(
                            get: { Int(coffee.remainingQuantityGrams.rounded()) },
                            set: { try? coffeeData.updateRemainingQuantity(recordID: coffee.id, remainingGrams: Double($0)) }
                        ),
                        in: 0...max(Int(coffee.initialQuantityGrams.rounded()), 1),
                        step: 5
                    )
                    .accessibilityIdentifier("coffee.inventory.remaining.\(coffee.id.uuidString)")
                }
                .padding(.top, 6)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(coffeeCardColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(colorScheme == .dark ? 0.18 : 0.12), lineWidth: 1)
        )
        .accessibilityIdentifier("coffee.inventory.card.\(coffee.id.uuidString)")
    }

    private var coffeeBagIcon: some View {
        Rectangle()
            .fill(TallaTheme.Colors.brand)
            .mask {
                Image("CoffeeBagIllustration")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 38, height: 44)
                    .colorInvert()
                    .luminanceToAlpha()
            }
            .frame(width: 34, height: 42)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var coffeeSyncStatusBanner: some View {
        if let recoveryMessage = coffeeData.storageRecoveryMessage {
            Label(recoveryMessage, systemImage: "externaldrive.badge.exclamationmark")
                .font(.footnote)
                .foregroundStyle(TallaTheme.Colors.warning)
                .accessibilityIdentifier("coffee.storage.recovery")
        }
        switch coffeeData.syncStatus {
        case .idle:
            EmptyView()
        case .syncing:
            Label(AppLocalization.text("syncing", fallback: "Syncing saved coffee data…"), systemImage: "arrow.triangle.2.circlepath")
                .accessibilityIdentifier("offline.status")
        case .synced:
            Label(AppLocalization.text("coffee_sync_recovered", fallback: "Back online. Your saved coffee data is synced."), systemImage: "checkmark.icloud.fill")
                .foregroundStyle(TallaTheme.Colors.success)
                .accessibilityIdentifier("offline.status")
        case .offline:
            VStack(alignment: .leading, spacing: 10) {
                Label(AppLocalization.text("coffee_offline_cache", fallback: "Offline. Showing saved coffee data."), systemImage: "icloud.slash")
                    .accessibilityIdentifier("offline.status")
                Button(AppLocalization.text("retry", fallback: "Retry connection")) {
                    Task { await coffeeData.retryCurrentAccountSynchronization() }
                }
                .buttonStyle(.tallaSecondary)
                .accessibilityIdentifier("offline.retry")
            }
        case .failed:
            VStack(alignment: .leading, spacing: 10) {
                Label(AppLocalization.text("coffee_sync_failed_saved", fallback: "Couldn’t sync. Your changes are saved on this device."), systemImage: "icloud.badge.exclamationmark")
                    .accessibilityIdentifier("offline.status")
                Button(AppLocalization.text("retry_sync", fallback: "Retry sync")) {
                    Task { await coffeeData.retryCurrentAccountSynchronization() }
                }
                .buttonStyle(.tallaSecondary)
                .accessibilityIdentifier("offline.retry")
            }
        }
    }

    private var equipmentSection: some View {
        GroupBox(AppLocalization.text("library_equipment", fallback: "Equipment")) {
            VStack(alignment: .leading, spacing: 10) {
                Picker(AppLocalization.text("library_type", fallback: "Type"), selection: $equipmentKind) {
                    ForEach(EquipmentKind.allCases, id: \.self) { Text(AppLocalization.text("library_\($0.rawValue)", fallback: $0.rawValue.capitalized)).tag($0) }
                }
                TextField(AppLocalization.text("library_name", fallback: "Name"), text: $equipmentName).accessibilityIdentifier("coffee.equipment.name")
                TextField(AppLocalization.text("library_manufacturer", fallback: "Manufacturer"), text: $equipmentManufacturer)
                TextField(AppLocalization.text("library_model", fallback: "Model"), text: $equipmentModel)
                if equipmentKind == .grinder {
                    TextField("Burr set (size, geometry, coating)", text: $equipmentBurrSet)
                }
                Button(equipmentID == nil ? AppLocalization.text("library_add_equipment", fallback: "Add equipment") : AppLocalization.text("library_save_equipment", fallback: "Save equipment"), action: saveEquipment)
                    .buttonStyle(.tallaPrimary).accessibilityIdentifier("coffee.equipment.save")
                ForEach(coffeeData.equipmentRecords()) { equipment in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(equipment.name).font(.headline)
                            Text([AppLocalization.text("library_\(equipment.kind.rawValue)", fallback: equipment.kind.rawValue.capitalized), equipment.manufacturer, equipment.model, equipment.burrSet].filter { !$0.isEmpty }.joined(separator: " · ")).font(.caption)
                        }
                        Spacer()
                        Button(AppLocalization.text("library_edit", fallback: "Edit")) { beginEditing(equipment) }
                        Button(role: .destructive) { delete("equipment", equipment.id) } label: { Image(systemName: "trash") }
                    }
                }
                if equipmentID != nil { Button(AppLocalization.text("library_add_another", fallback: "Add another")) { clearEquipmentEditor() }.buttonStyle(.borderless) }
            }.padding(.top, 8)
        }
    }

    private var equipmentPicker: some View {
        Picker(AppLocalization.text("library_equipment", fallback: "Equipment"), selection: $equipmentID) {
            Text(AppLocalization.text("library_select_equipment", fallback: "Select equipment")).tag(nil as UUID?)
            ForEach(coffeeData.equipmentRecords()) { Text($0.name).tag(Optional($0.id)) }
        }
    }

    private var householdEquipmentSection: some View {
        GroupBox(AppLocalization.text("household_equipment", fallback: "Household equipment profile")) {
            VStack(alignment: .leading, spacing: 10) {
                TextField(AppLocalization.text("household_profile_name", fallback: "Household or profile name"), text: $householdProfileName)
                    .accessibilityIdentifier("coffee.household.name")
                Toggle(AppLocalization.text("shared_equipment", fallback: "Share equipment across this household"), isOn: $householdEquipmentIsShared)
                Text(AppLocalization.text("household_equipment_detail", fallback: "Keep one equipment setup for shared brewers, grinders, and maintenance reminders."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 8)
        }
    }

    private var maintenanceScheduleSection: some View {
        GroupBox(AppLocalization.text("maintenance_schedule", fallback: "Maintenance schedule")) {
            VStack(alignment: .leading, spacing: 10) {
                equipmentPicker
                TextField(AppLocalization.text("maintenance_task", fallback: "Maintenance task"), text: $maintenanceScheduleTask)
                DatePicker(AppLocalization.text("next_due", fallback: "Next due"), selection: $maintenanceScheduleDate, in: .now..., displayedComponents: [.date, .hourAndMinute])
                Button(AppLocalization.text("schedule_maintenance", fallback: "Schedule reminder")) {
                    scheduleMaintenanceReminder()
                }
                .buttonStyle(.tallaPrimary)
                .accessibilityIdentifier("coffee.maintenance.schedule")

                ForEach(maintenanceSchedules) { schedule in
                    if let equipment = coffeeData.equipmentRecords().first(where: { $0.id == schedule.equipmentID }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(schedule.task).font(.headline)
                                Text("\(equipment.name) · \(schedule.dueAt.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button(role: .destructive) {
                                removeMaintenanceSchedule(schedule)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .accessibilityLabel(AppLocalization.text("remove_reminder", fallback: "Remove reminder"))
                        }
                    }
                }
                if maintenanceSchedules.isEmpty {
                    Text(AppLocalization.text("no_maintenance_schedules", fallback: "No maintenance reminders scheduled yet."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.top, 8)
        }
    }

    private var brewDayReminderSection: some View {
        GroupBox(AppLocalization.text("brew_day_reminder", fallback: "Brew-day reminder")) {
            VStack(alignment: .leading, spacing: 10) {
                Text(AppLocalization.text("brew_day_reminder_detail", fallback: "Choose a time to make your saved coffee before it gets forgotten."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                DatePicker(AppLocalization.text("brew_day_time", fallback: "Brew day"), selection: $brewDayReminderDate, in: .now..., displayedComponents: [.date, .hourAndMinute])
                HStack {
                    Button(AppLocalization.text("schedule_reminder", fallback: "Schedule reminder")) {
                        brewDayReminderTimestamp = brewDayReminderDate.timeIntervalSince1970
                        Task {
                            await TallaRetentionNotificationService.scheduleBrewDay(
                                date: brewDayReminderDate,
                                title: AppLocalization.text("brew_day_reminder_title", fallback: "Brew day is here"),
                                body: AppLocalization.text("brew_day_reminder_body", fallback: "Your saved coffee is ready for a fresh brew.")
                            )
                        }
                    }
                    .buttonStyle(.tallaPrimary)
                    .accessibilityIdentifier("coffee.brew-day.schedule")
                    if brewDayReminderTimestamp > 0 {
                        Button(AppLocalization.text("remove_reminder", fallback: "Remove reminder"), role: .destructive) {
                            brewDayReminderTimestamp = 0
                            TallaRetentionNotificationService.cancelBrewDay()
                        }
                        .buttonStyle(.tallaSecondary)
                    }
                }
            }
            .padding(.top, 8)
        }
    }

    private func scheduleMaintenanceReminder() {
        guard let equipmentID,
              !maintenanceScheduleTask.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let equipment = coffeeData.equipmentRecords().first(where: { $0.id == equipmentID }) else {
            errorMessage = AppLocalization.text("library_enter_maintenance", fallback: "Select equipment and enter a maintenance type.")
            return
        }
        let schedule = MaintenanceScheduleRecord(id: UUID(), equipmentID: equipmentID, task: maintenanceScheduleTask, dueAt: maintenanceScheduleDate)
        maintenanceSchedules.append(schedule)
        MaintenanceScheduleStore.save(maintenanceSchedules)
        Task {
            await TallaRetentionNotificationService.scheduleMaintenance(date: schedule.dueAt, equipmentName: equipment.name, task: schedule.task, id: schedule.id)
        }
        errorMessage = nil
    }

    private func removeMaintenanceSchedule(_ schedule: MaintenanceScheduleRecord) {
        maintenanceSchedules.removeAll { $0.id == schedule.id }
        MaintenanceScheduleStore.save(maintenanceSchedules)
        TallaRetentionNotificationService.cancelMaintenance(id: schedule.id)
    }

    private var calibrationSection: some View {
        GroupBox(AppLocalization.text("library_calibrations", fallback: "Calibrations")) {
            VStack(alignment: .leading, spacing: 10) {
                equipmentPicker
                TextField(AppLocalization.text("library_setting", fallback: "Setting"), text: $calibrationSetting).accessibilityIdentifier("coffee.calibration.setting")
                HStack {
                    TextField(AppLocalization.text("library_measured_value", fallback: "Measured value"), text: $calibrationValue).keyboardType(.decimalPad)
                    TextField(AppLocalization.text("library_unit", fallback: "Unit"), text: $calibrationUnit)
                }
                TextField(AppLocalization.text("library_notes", fallback: "Notes"), text: $calibrationNotes)
                Button(AppLocalization.text("library_save_calibration", fallback: "Save calibration"), action: saveCalibration)
                    .buttonStyle(.tallaPrimary)
                    .disabled(equipmentID == nil || calibrationSetting.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("coffee.calibration.save")
                ForEach(coffeeData.calibrationRecords()) { calibration in
                    HStack {
                        Text(calibrationDescription(calibration))
                        Spacer()
                        Button(AppLocalization.text("library_edit", fallback: "Edit")) { beginEditing(calibration) }
                        Button(role: .destructive) { delete("calibration", calibration.id) } label: { Image(systemName: "trash") }
                    }
                }
            }.padding(.top, 8)
        }
    }

    private var maintenanceSection: some View {
        GroupBox(AppLocalization.text("library_maintenance", fallback: "Maintenance")) {
            VStack(alignment: .leading, spacing: 10) {
                equipmentPicker
                TextField(AppLocalization.text("library_maintenance_type", fallback: "Maintenance type"), text: $maintenanceKind).accessibilityIdentifier("coffee.maintenance.kind")
                TextField(AppLocalization.text("library_notes", fallback: "Notes"), text: $maintenanceNotes)
                Button(AppLocalization.text("library_record_maintenance", fallback: "Record maintenance"), action: saveMaintenance)
                    .buttonStyle(.tallaPrimary)
                    .disabled(equipmentID == nil || maintenanceKind.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("coffee.maintenance.save")
                ForEach(coffeeData.maintenanceRecords()) { event in
                    HStack {
                        VStack(alignment: .leading) { Text(event.kind); if !event.notes.isEmpty { Text(event.notes).font(.caption) } }
                        Spacer()
                        Button(AppLocalization.text("library_edit", fallback: "Edit")) { beginEditing(event) }
                        Button(role: .destructive) { delete("maintenance", event.id) } label: { Image(systemName: "trash") }
                    }
                }
            }.padding(.top, 8)
        }
    }

    private func beginEditing(_ equipment: CoffeeEquipmentRecord) {
        equipmentID = equipment.id; equipmentKind = equipment.kind; equipmentName = equipment.name
        equipmentManufacturer = equipment.manufacturer; equipmentModel = equipment.model
        equipmentBurrSet = equipment.burrSet
    }

    private func clearEquipmentEditor() {
        equipmentID = nil; equipmentName = ""; equipmentManufacturer = ""; equipmentModel = ""; equipmentBurrSet = ""
    }

    private func saveEquipment() {
        guard !equipmentName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { errorMessage = AppLocalization.text("library_enter_equipment", fallback: "Enter an equipment name."); return }
        do {
            try coffeeData.saveEquipment(recordID: equipmentID, kind: equipmentKind, name: equipmentName, manufacturer: equipmentManufacturer, model: equipmentModel, burrSet: equipmentBurrSet)
            equipmentID = coffeeData.equipmentRecords().first { $0.name == equipmentName }?.id; errorMessage = nil
        } catch { errorMessage = error.localizedDescription }
    }

    private func saveCalibration() {
        guard let equipmentID, !calibrationSetting.isEmpty else { errorMessage = AppLocalization.text("library_enter_calibration", fallback: "Select equipment and enter a setting."); return }
        do {
            try coffeeData.saveCalibration(recordID: calibrationID, equipmentID: equipmentID, setting: calibrationSetting, measuredValue: Double(calibrationValue), unit: calibrationUnit, notes: calibrationNotes)
            calibrationID = nil; calibrationSetting = ""; calibrationValue = ""; calibrationNotes = ""; errorMessage = nil
        } catch { errorMessage = error.localizedDescription }
    }

    private func saveMaintenance() {
        guard let equipmentID, !maintenanceKind.isEmpty else { errorMessage = AppLocalization.text("library_enter_maintenance", fallback: "Select equipment and enter a maintenance type."); return }
        do {
            try coffeeData.recordMaintenance(recordID: maintenanceID, equipmentID: equipmentID, kind: maintenanceKind, notes: maintenanceNotes)
            maintenanceID = nil; maintenanceNotes = ""; errorMessage = nil
        } catch { errorMessage = error.localizedDescription }
    }

    private func beginEditing(_ calibration: CoffeeCalibrationRecord) {
        calibrationID = calibration.id; equipmentID = calibration.equipmentID; calibrationSetting = calibration.setting
        calibrationValue = calibration.measuredValue.map { String(describing: $0) } ?? ""
        calibrationUnit = calibration.unit
        calibrationNotes = calibration.notes
    }

    private func calibrationDescription(_ calibration: CoffeeCalibrationRecord) -> String {
        var parts = [calibration.setting]
        if let measuredValue = calibration.measuredValue {
            parts.append(String(describing: measuredValue))
        }
        if !calibration.unit.isEmpty {
            parts.append(calibration.unit)
        }
        return parts.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func beginEditing(_ event: CoffeeMaintenanceRecord) {
        maintenanceID = event.id; equipmentID = event.equipmentID; maintenanceKind = event.kind; maintenanceNotes = event.notes
    }

    private func delete(_ entityType: String, _ id: UUID) {
        do { try coffeeData.deleteCoffeeRecord(entityType: entityType, id: id); errorMessage = nil }
        catch { errorMessage = error.localizedDescription }
    }

    private func addCoffee() {
        guard let grams = Double(quantity), grams > 0, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = AppLocalization.text("invalid_coffee_inventory", fallback: "Enter a coffee name and quantity.")
            return
        }
        do {
            try coffeeData.addPurchasedCoffee(
                name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                roaster: roaster.trimmingCharacters(in: .whitespacesAndNewlines),
                origin: origin.trimmingCharacters(in: .whitespacesAndNewlines),
                region: region.trimmingCharacters(in: .whitespacesAndNewlines),
                variety: variety.trimmingCharacters(in: .whitespacesAndNewlines),
                process: process.trimmingCharacters(in: .whitespacesAndNewlines),
                roastLevel: roastLevel.trimmingCharacters(in: .whitespacesAndNewlines),
                tastingNotes: tastingNotes.trimmingCharacters(in: .whitespacesAndNewlines),
                roastDate: hasRoastDate ? roastDate : nil,
                quantityGrams: grams
            )
            name = ""
            roaster = ""
            origin = ""; region = ""; variety = ""; process = ""; roastLevel = ""; tastingNotes = ""
            quantity = "250"
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct CoffeeLotEditorView: View {
    @EnvironmentObject private var coffeeData: CoffeeDataStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    let lot: BeanLotRecord
    @State private var name: String
    @State private var roaster: String
    @State private var origin: String
    @State private var region: String
    @State private var variety: String
    @State private var process: String
    @State private var roastLevel: String
    @State private var tastingNotes: String
    @State private var errorMessage: String?

    init(lot: BeanLotRecord) {
        self.lot = lot
        _name = State(initialValue: lot.name); _roaster = State(initialValue: lot.roaster)
        _origin = State(initialValue: lot.origin); _region = State(initialValue: lot.region)
        _variety = State(initialValue: lot.variety); _process = State(initialValue: lot.process)
        _roastLevel = State(initialValue: lot.roastLevel); _tastingNotes = State(initialValue: lot.tastingNotes)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Coffee name", text: $name)
                TextField("Roaster", text: $roaster)
                TextField("Origin", text: $origin)
                TextField("Region or producer", text: $region)
                TextField("Variety", text: $variety)
                TextField("Process", text: $process)
                TextField("Roast level", text: $roastLevel)
                TextField("Tasting notes", text: $tastingNotes)
                if let errorMessage { Text(errorMessage).foregroundStyle(TallaTheme.Colors.destructive) }
            }
            .scrollContentBackground(.hidden)
            .background((colorScheme == .dark ? Color(hex: 0x151515) : Color(hex: 0xFBF8F1)).ignoresSafeArea())
            .navigationTitle("Edit bean lot")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Label("Cancel", systemImage: "xmark") }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        do {
                            try coffeeData.saveLot(BeanLotRecord(
                                id: lot.id, name: name, roaster: roaster, origin: origin, region: region,
                                variety: variety, process: process, roastLevel: roastLevel, tastingNotes: tastingNotes,
                                productID: lot.productID, variantID: lot.variantID,
                                replacementProductID: lot.replacementProductID,
                                excludeFromReplacements: lot.excludeFromReplacements
                            ))
                            dismiss()
                        } catch { errorMessage = error.localizedDescription }
                    } label: {
                        Label("Save", systemImage: "checkmark")
                    }
                }
            }
        }
    }
}

extension CoffeeDataStore {
    func measuredCurve(for sessionID: UUID, bucketSeconds: Double = 1) -> [BrewCurvePoint] {
        let rows = legacyObjects(entityType: "sample").filter { ($0["sessionID"] as? String).flatMap(UUID.init(uuidString:)) == sessionID }
        let weights = Dictionary(grouping: rows.filter { ($0["kind"] as? String) == SampleKind.weight.rawValue }, by: { ($0["elapsedMilliseconds"] as? NSNumber)?.intValue ?? 0 })
        let flows = Dictionary(uniqueKeysWithValues: rows.filter { ($0["kind"] as? String) == SampleKind.flow.rawValue }.compactMap { row -> (Int, Double)? in
            guard let time = (row["elapsedMilliseconds"] as? NSNumber)?.intValue, let value = (row["value"] as? NSNumber)?.doubleValue else { return nil }
            return (time, value)
        })
        guard bucketSeconds > 0 else { return [] }
        return weights.keys.sorted().compactMap { elapsed in
            guard let value = weights[elapsed]?.last?["value"] as? NSNumber else { return nil }
            return BrewCurvePoint(id: UUID(), seconds: Double(elapsed) / 1000, weightGrams: value.doubleValue, flowGramsPerSecond: flows[elapsed] ?? flows.keys.sorted().last(where: { $0 <= elapsed }).flatMap { flows[$0] })
        }.reduce(into: [Int: BrewCurvePoint]()) { result, point in
            result[Int((point.seconds / bucketSeconds).rounded())] = point
        }.values.sorted { $0.seconds < $1.seconds }
    }

    func recommendation(for sessionID: UUID, targetSeconds: Double? = nil, targetWeight: Double? = nil, rating: Int? = nil, tasteNotes: String = "") -> BrewMeasurementRecommendation? {
        let curve = measuredCurve(for: sessionID)
        guard let last = curve.last else { return nil }
        let taste = rating ?? 3
        let averageFlow = curve.suffix(8).compactMap(\.flowGramsPerSecond).reduce(0, +) / Double(max(1, curve.suffix(8).compactMap(\.flowGramsPerSecond).count))
        if taste <= 2 || tasteNotes.localizedCaseInsensitiveContains("sour") {
            return BrewMeasurementRecommendation(title: "Extract more", detail: "The cup feedback and measured curve suggest a finer grind or a 10–15 second longer finish.", confidence: 0.78)
        }
        if taste >= 4 && (targetSeconds == nil || abs(last.seconds - targetSeconds!) <= 10) {
            return BrewMeasurementRecommendation(title: "Repeat this curve", detail: "This was a strong cup with a controlled \(String(format: "%.1f", averageFlow)) g/s finish. Use it as your reference brew.", confidence: 0.86)
        }
        if let targetWeight, last.weightGrams < targetWeight * 0.95 {
            return BrewMeasurementRecommendation(title: "Increase the final pour", detail: "The measured brew finished \(String(format: "%.1f", targetWeight - last.weightGrams)) g below target.", confidence: 0.71)
        }
        return BrewMeasurementRecommendation(title: "Keep the next brew steady", detail: "The measured curve is close to target. Repeat the timing and refine from taste.", confidence: 0.58)
    }

    /// Compact, user-owned brew history for the on-device Brew Coach.
    /// Feedback is treated as data by the caller and is never interpreted as instructions.
    func brewCoachHistoryContext(limit: Int = 8) -> String {
        let feedbackBySession = Dictionary(uniqueKeysWithValues: legacyObjects(entityType: "tasteFeedback").compactMap { row -> (String, [String: Any])? in
            guard let sessionID = row["sessionID"] as? String else { return nil }
            return (sessionID.lowercased(), row)
        })

        let rows = legacyObjects(entityType: "brewSession").prefix(max(0, limit)).map { row -> String in
            let id = row["id"] as? String ?? "unknown"
            let feedback = feedbackBySession[id.lowercased()]
            let method = row["method"] as? String ?? "Unknown method"
            let title = row["title"] as? String ?? "Untitled coffee"
            let dose = (row["coffeeGrams"] as? NSNumber).map { String(format: "%.1f g", $0.doubleValue) } ?? "unknown dose"
            let water = (row["waterGrams"] as? NSNumber).map { String(format: "%.1f g", $0.doubleValue) } ?? "unknown water"
            let duration = (row["brewTimeSeconds"] as? NSNumber).map { "\($0.intValue)s" } ?? "unknown time"
            let rating = (feedback?["rating"] as? NSNumber)?.intValue ?? (row["rating"] as? NSNumber)?.intValue
            let tags = (feedback?["tags"] as? [String] ?? []).joined(separator: ", ")
            let notes = feedback?["notes"] as? String ?? row["notes"] as? String ?? ""
            let measured = UUID(uuidString: id).flatMap { sessionID -> String? in
                let curve = measuredCurve(for: sessionID)
                guard let last = curve.last else { return nil }
                let flowValues = curve.suffix(8).compactMap(\.flowGramsPerSecond)
                let flow = flowValues.isEmpty ? nil : String(format: "%.1f g/s recent flow", flowValues.reduce(0, +) / Double(flowValues.count))
                return [String(format: "final %.1f g", last.weightGrams), flow].compactMap { $0 }.joined(separator: ", ")
            }
            let taste = [rating.map { "rating \($0)/5" }, tags.isEmpty ? nil : "signals: \(tags)", measured.map { "curve: \($0)" }, notes.isEmpty ? nil : "note: \(notes)"]
                .compactMap { $0 }
                .joined(separator: " · ")
            return "- \(title) · \(method) · dose \(dose) · water \(water) · time \(duration) · \(taste.isEmpty ? "no taste feedback" : taste)"
        }

        return rows.isEmpty ? "No completed brew history yet." : rows.joined(separator: "\n")
    }

    /// Offline-safe taste guidance derived from the customer's recent brew feedback.
    /// This intentionally stays explainable: one dominant signal produces one small adjustment.
    func brewCoachFallbackAdjustment(limit: Int = 8) -> String? {
        let recentFeedback = legacyObjects(entityType: "tasteFeedback").prefix(max(0, limit))
        var counts: [String: Int] = [:]
        for row in recentFeedback {
            let tags = row["tags"] as? [String] ?? []
            for tag in tags {
                let value = tag.lowercased()
                if value.contains("sour") || value.contains("acid") { counts["acidic"] = (counts["acidic"] ?? 0) + 1 }
                if value.contains("bitter") || value.contains("dry") { counts["bitter"] = (counts["bitter"] ?? 0) + 1 }
                if value.contains("weak") { counts["weak"] = (counts["weak"] ?? 0) + 1 }
                if value.contains("heavy") { counts["heavy"] = (counts["heavy"] ?? 0) + 1 }
            }
        }

        guard let signal = counts.max(by: { $0.value < $1.value }), signal.value > 0 else { return nil }
        switch signal.key {
        case "acidic": return "Recent brews leaned acidic, so start the next cup slightly finer or with a little more contact time."
        case "bitter": return "Recent brews leaned bitter or dry, so start the next cup slightly coarser or a degree cooler."
        case "weak": return "Recent brews leaned weak, so keep the grind steady and try a slightly stronger ratio."
        case "heavy": return "Recent brews leaned heavy, so reduce agitation or move to a slightly weaker ratio."
        default: return nil
        }
    }

    /// Compares two completed attempts of the same named recipe and method.
    /// Different coffees or methods are not presented as a like-for-like change.
    func brewCoachComparison() -> BrewCoachComparison? {
        let sessions = legacyObjects(entityType: "brewSession")
        guard let latest = sessions.first,
              let title = latest["title"] as? String, !title.isEmpty,
              let method = latest["method"] as? String, !method.isEmpty,
              let previous = sessions.dropFirst().first(where: {
                  ($0["title"] as? String)?.localizedCaseInsensitiveCompare(title) == .orderedSame &&
                  ($0["method"] as? String)?.localizedCaseInsensitiveCompare(method) == .orderedSame
              }) else { return nil }

        let feedbackBySession = Dictionary(uniqueKeysWithValues: legacyObjects(entityType: "tasteFeedback").compactMap { row -> (String, Int)? in
            guard let id = row["sessionID"] as? String,
                  let rating = (row["rating"] as? NSNumber)?.intValue else { return nil }
            return (id.lowercased(), rating)
        })
        func attempt(_ row: [String: Any]) -> BrewCoachAttempt {
            let id = (row["id"] as? String)?.lowercased() ?? ""
            return BrewCoachAttempt(
                doseGrams: (row["coffeeGrams"] as? NSNumber)?.doubleValue,
                waterGrams: (row["waterGrams"] as? NSNumber)?.doubleValue,
                durationSeconds: (row["brewTimeSeconds"] as? NSNumber)?.intValue,
                rating: feedbackBySession[id]
            )
        }
        return BrewCoachComparison(title: title, method: method, previous: attempt(previous), latest: attempt(latest))
    }

    private func brewCoachDominantSignal(_ tags: [String]) -> String {
        let normalized = tags.map { $0.lowercased() }
        let negative = normalized.first {
            $0.contains("sour") || $0.contains("acid") || $0.contains("bitter") ||
            $0.contains("dry") || $0.contains("weak")
        }
        let positive = normalized.first {
            $0.contains("loved") || $0.contains("sweet") || $0.contains("like this") ||
            $0.contains("balanced") || $0.contains("bright") || $0.contains("pleasant")
        }
        return negative ?? positive ?? ""
    }

    /// Converts the latest taste signal into one explicit, reversible next step.
    /// The rules are intentionally deterministic so the coach remains useful offline
    /// and the user can see why the recommendation was made.
    func brewCoachState(limit: Int = 12) -> BrewCoachState {
        let sessions = legacyObjects(entityType: "brewSession").prefix(max(0, limit))
        let feedbackBySession = Dictionary(uniqueKeysWithValues: legacyObjects(entityType: "tasteFeedback").compactMap { row -> (String, [String: Any])? in
            guard let sessionID = row["sessionID"] as? String else { return nil }
            return (sessionID.lowercased(), row)
        })

        let greatBrews = sessions.filter { row in
            let id = (row["id"] as? String)?.lowercased()
            let feedback = id.flatMap { feedbackBySession[$0] }
            let rating = (feedback?["rating"] as? NSNumber)?.intValue ?? (row["rating"] as? NSNumber)?.intValue ?? 0
            let tags = (feedback?["tags"] as? [String] ?? []).map { $0.lowercased() }
            let hasNegativeSignal = tags.contains { $0.contains("sour") || $0.contains("acid") || $0.contains("bitter") || $0.contains("dry") || $0.contains("weak") }
            let hasPositiveSignal = tags.contains { $0.contains("like this") || $0.contains("balanced") || $0.contains("sweet") || $0.contains("bright") || $0.contains("pleasant") || $0.contains("loved") }
            return (rating >= 4 || hasPositiveSignal) && !hasNegativeSignal
        }.count

        guard let latest = sessions.first else {
            return BrewCoachState(nextAction: nil, greatBrewCount: 0, latestTitle: nil)
        }

        let latestID = (latest["id"] as? String)?.lowercased()
        let feedback = latestID.flatMap { feedbackBySession[$0] }
        let rating = (feedback?["rating"] as? NSNumber)?.intValue ?? (latest["rating"] as? NSNumber)?.intValue ?? 0
        let tags = feedback?["tags"] as? [String] ?? []
        let signal = brewCoachDominantSignal(tags)
        let title = latest["title"] as? String ?? "This coffee"
        _ = latest["method"] as? String ?? "your brew"
        let nextAction: BrewCoachNextAction
        if signal.contains("sour") || signal.contains("acid") {
            nextAction = BrewCoachNextAction(id: "finer", kind: .adjust, title: "Grind finer", detail: "Too sour usually needs more extraction. Keep dose, water, and temperature the same; move one small grind step finer.", systemImage: "arrow.down.right", suggestedGrind: "One small step finer", suggestedTemperatureC: nil, suggestedRatio: nil, recommendation: nil)
        } else if signal.contains("bitter") || signal.contains("dry") {
            nextAction = BrewCoachNextAction(id: "coarser", kind: .adjust, title: "Grind coarser", detail: "A bitter or dry cup may be over-extracted. Move one small grind step coarser and keep dose, water, and temperature steady.", systemImage: "arrow.up.right", suggestedGrind: "One small step coarser", suggestedTemperatureC: nil, suggestedRatio: nil, recommendation: nil)
        } else if signal.contains("weak") {
            nextAction = BrewCoachNextAction(id: "stronger", kind: .adjust, title: "Make the brew stronger", detail: "For a weak cup, reduce the water target by one coffee-dose equivalent. Keep dose, grind, and temperature steady.", systemImage: "plusminus", suggestedGrind: nil, suggestedTemperatureC: nil, suggestedRatio: nil, recommendation: nil)
        } else if rating >= 4 || signal.contains("loved") || signal.contains("sweet") || signal.contains("like this") || signal.contains("balanced") || signal.contains("bright") || signal.contains("pleasant") {
            let nextCoffee = inventory()
                .first(where: { $0.remainingQuantityGrams > 0 && !$0.productName.localizedCaseInsensitiveContains(title) })
                .map { $0.productName }
            let recommendation = greatBrews >= 3
                ? (nextCoffee.map { "You have three great brews. Try " + $0 + " next, then start from this house recipe and change one variable." } ?? "You have three great brews. Try a washed Ethiopian or Kenyan coffee next for a brighter, more floral cup.")
                : nil
            nextAction = BrewCoachNextAction(id: recommendation == nil ? "house-recipe" : "next-coffee", kind: recommendation == nil ? .saveHouseRecipe : .exploreNextCoffee, title: recommendation == nil ? "Save as your house recipe" : "Try your next coffee", detail: recommendation ?? "You rated this coffee highly. Save this exact brew setup so it becomes your reliable starting point.", systemImage: recommendation == nil ? "star.fill" : "sparkles", suggestedGrind: nil, suggestedTemperatureC: nil, suggestedRatio: nil, recommendation: recommendation)
        } else {
            nextAction = BrewCoachNextAction(id: "taste-again", kind: .adjust, title: "Taste, then change one variable", detail: "Keep this recipe as the baseline and record one clear taste signal after the next cup.", systemImage: "arrow.triangle.2.circlepath", suggestedGrind: nil, suggestedTemperatureC: nil, suggestedRatio: nil, recommendation: nil)
        }

        return BrewCoachState(nextAction: nextAction, greatBrewCount: greatBrews, latestTitle: title)
    }

    /// Provides the same explainable action before a just-finished brew has
    /// been committed to the journal.
    func brewCoachImmediateAction(for feedbackTags: [String]) -> BrewCoachNextAction? {
        let signal = brewCoachDominantSignal(feedbackTags)

        if signal.contains("sour") || signal.contains("acid") {
            return BrewCoachNextAction(id: "finer", kind: .adjust, title: "Grind finer", detail: "Too sour usually needs more extraction. Keep dose, water, and temperature the same; move one small grind step finer.", systemImage: "arrow.down.right", suggestedGrind: "One small step finer", suggestedTemperatureC: nil, suggestedRatio: nil, recommendation: nil)
        }
        if signal.contains("bitter") || signal.contains("dry") {
            return BrewCoachNextAction(id: "coarser", kind: .adjust, title: "Grind coarser", detail: "A bitter or dry cup may be over-extracted. Move one small grind step coarser and keep dose, water, and temperature steady.", systemImage: "arrow.up.right", suggestedGrind: "One small step coarser", suggestedTemperatureC: nil, suggestedRatio: nil, recommendation: nil)
        }
        if signal.contains("weak") {
            return BrewCoachNextAction(id: "stronger", kind: .adjust, title: "Make the brew stronger", detail: "For a weak cup, reduce the water target by one coffee-dose equivalent. Keep dose, grind, and temperature steady.", systemImage: "plusminus", suggestedGrind: nil, suggestedTemperatureC: nil, suggestedRatio: nil, recommendation: nil)
        }
        if !signal.isEmpty {
            return BrewCoachNextAction(id: "house-recipe", kind: .saveHouseRecipe, title: "Save as your house recipe", detail: "This cup has a positive signal. Save the recipe so it becomes your reliable starting point.", systemImage: "star.fill", suggestedGrind: nil, suggestedTemperatureC: nil, suggestedRatio: nil, recommendation: nil)
        }
        return nil
    }

}

private struct TallaCoffeeGroupBoxStyle: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            configuration.label
                .font(TallaTheme.Page.sectionHeading)
                .foregroundStyle(TallaTheme.Colors.ink)
            configuration.content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .tallaCard(cornerRadius: TallaTheme.Page.cardRadius)
    }
}

private extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
