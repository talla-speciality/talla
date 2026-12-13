import Foundation
@preconcurrency import CoreBluetooth

/// Read-only BLE adapters for protocols with public enough framing to support
/// discovery and weight telemetry without claiming vendor-specific features.
@MainActor
final class PublicProtocolScaleDriver: NSObject, @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    enum Kind: String {
        case felicita
        case decent
        case weightScaleService

        var displayName: String {
            switch self {
            case .felicita: return "Felicita"
            case .decent: return "Decent Scale"
            case .weightScaleService: return "BLE Weight Scale"
            }
        }

        var serviceUUID: CBUUID {
            switch self {
            case .felicita: return CBUUID(string: "FFE0")
            case .decent: return CBUUID(string: "FFF0")
            case .weightScaleService: return CBUUID(string: "181D")
            }
        }
    }

    struct Device: Equatable {
        let id: String
        let name: String
        let modelName: String
    }

    let kind: Kind
    var onDevicesChanged: (([Device]) -> Void)?
    var onConnecting: ((String) -> Void)?
    var onConnected: ((String) -> Void)?
    var onDisconnected: (() -> Void)?
    var onError: ((String) -> Void)?
    var onWeightChanged: ((Double) -> Void)?

    private var centralManager: CBCentralManager?
    private var peripheralsByID: [String: CBPeripheral] = [:]
    private var devicesByID: [String: Device] = [:]
    private var connectedPeripheral: CBPeripheral?
    private var notifyCharacteristic: CBCharacteristic?
    private var commandCharacteristic: CBCharacteristic?
    private var scanTask: Task<Void, Never>?
    private var shouldStartScanning = false
    private var failureDisconnectID: UUID?

    init(kind: Kind) { self.kind = kind; super.init() }

    deinit { scanTask?.cancel() }

    func scan(duration: TimeInterval = 5) {
        scanTask?.cancel()
        peripheralsByID = [:]
        devicesByID = [:]
        onDevicesChanged?([])
        shouldStartScanning = true
        if centralManager == nil { centralManager = CBCentralManager(delegate: self, queue: .main) }
        else { beginScanningIfReady() }
        scanTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            self?.stopScanning()
        }
    }

    func stopScanning() {
        scanTask?.cancel(); scanTask = nil; shouldStartScanning = false
        centralManager?.stopScan()
    }

    func connect(to id: String) {
        guard let peripheral = peripheralsByID[id], let centralManager else {
            onError?("The (kind.displayName) is no longer available. Scan again.")
            return
        }
        stopScanning()
        connectedPeripheral = peripheral
        peripheral.delegate = self
        onConnecting?(devicesByID[id]?.name ?? kind.displayName)
        centralManager.connect(peripheral)
    }

    func disconnect() {
        guard let connectedPeripheral else { return }
        centralManager?.cancelPeripheralConnection(connectedPeripheral)
    }

    func tare() { onWeightChanged?(0) }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn: beginScanningIfReady()
        case .poweredOff: reportBluetoothUnavailable("Bluetooth is off. Turn it on to connect (kind.displayName).")
        case .unauthorized: reportBluetoothUnavailable("Bluetooth access is required to connect (kind.displayName).")
        case .unsupported: reportBluetoothUnavailable("This device does not support Bluetooth Low Energy.")
        default: break
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let advertisedName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let rawName = (advertisedName ?? peripheral.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let services = (advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID]) ?? []
        let normalized = rawName.lowercased()
        let matches: Bool
        switch kind {
        case .felicita: matches = normalized.contains("felicita")
        case .decent: matches = normalized.contains("decent") || normalized.contains("buttshaus")
        case .weightScaleService: matches = services.contains(CBUUID(string: "181D"))
        }
        guard matches else { return }
        let id = peripheral.identifier.uuidString
        peripheralsByID[id] = peripheral
        devicesByID[id] = Device(id: id, name: rawName.isEmpty ? kind.displayName : rawName, modelName: modelName(for: rawName))
        onDevicesChanged?(devicesByID.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending })
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([kind.serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        clearConnection(); onError?(error?.localizedDescription ?? "Could not connect to \(kind.displayName).")
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        if failureDisconnectID == peripheral.identifier { failureDisconnectID = nil; clearConnection(); return }
        clearConnection()
        if let error { onError?("\(kind.displayName) disconnected: \(error.localizedDescription)") }
        else { onDisconnected?() }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error { failConnection("Could not read \(kind.displayName) services: \(error.localizedDescription)"); return }
        guard let service = peripheral.services?.first(where: { $0.uuid == kind.serviceUUID }) else {
            failConnection("This device does not expose the supported \(kind.displayName) service."); return
        }
        let characteristicUUIDs: [CBUUID]
        switch kind {
        case .felicita: characteristicUUIDs = [CBUUID(string: "FFE1")]
        case .decent: characteristicUUIDs = [CBUUID(string: "FFF4"), CBUUID(string: "36F5")]
        case .weightScaleService: characteristicUUIDs = [CBUUID(string: "2A9D")]
        }
        peripheral.discoverCharacteristics(characteristicUUIDs, for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        if let error { failConnection("Could not read \(kind.displayName) controls: \(error.localizedDescription)"); return }
        let characteristics = service.characteristics ?? []
        let notifyUUID = kind == .felicita ? CBUUID(string: "FFE1") : (kind == .decent ? CBUUID(string: "FFF4") : CBUUID(string: "2A9D"))
        guard let notify = characteristics.first(where: { $0.uuid == notifyUUID }) else {
            failConnection("This \(kind.displayName) uses an unsupported Bluetooth profile."); return
        }
        notifyCharacteristic = notify
        if kind == .decent { commandCharacteristic = characteristics.first(where: { $0.uuid == CBUUID(string: "36F5") }) }
        peripheral.setNotifyValue(true, for: notify)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard characteristic.uuid == notifyCharacteristic?.uuid else { return }
        if let error { failConnection("Could not start \(kind.displayName) live readings: \(error.localizedDescription)"); return }
        guard characteristic.isNotifying else { failConnection("\(kind.displayName) live readings are unavailable."); return }
        let id = peripheral.identifier.uuidString
        onConnected?(devicesByID[id]?.name ?? kind.displayName)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, characteristic.uuid == notifyCharacteristic?.uuid, let data = characteristic.value else { return }
        switch kind {
        case .felicita: parseFelicita(data)
        case .decent: parseDecent(data)
        case .weightScaleService: parseWeightScaleService(data)
        }
    }

    private func beginScanningIfReady() {
        guard shouldStartScanning, let centralManager, centralManager.state == .poweredOn else { return }
        centralManager.scanForPeripherals(withServices: kind == .weightScaleService ? [kind.serviceUUID] : nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    }

    private func parseFelicita(_ data: Data) {
        let bytes = [UInt8](data)
        guard bytes.count >= 9, bytes[3...8].allSatisfy({ (48...57).contains($0) }) else { return }
        let digits = bytes[3...8].reduce(0) { $0 * 10 + Int($1 - 48) }
        let sign = bytes[2] == 0x2D ? -1.0 : 1.0
        onWeightChanged?(sign * Double(digits) / 100.0)
    }

    private func parseDecent(_ data: Data) {
        let bytes = [UInt8](data)
        guard bytes.count >= 3 else { return }
        var raw = Int(bytes[bytes.count - 3]) | (Int(bytes[bytes.count - 2]) << 8) | (Int(bytes[bytes.count - 1]) << 16)
        if raw & 0x800000 != 0 { raw -= 0x1000000 }
        onWeightChanged?(Double(raw) / 10.0)
    }

    private func parseWeightScaleService(_ data: Data) {
        let bytes = [UInt8](data)
        guard bytes.count >= 3 else { return }
        let flags = bytes[0]
        let pounds = (flags & 0x01) != 0
        let raw = UInt16(bytes[1]) | (UInt16(bytes[2]) << 8)
        var exponent = Int(raw >> 12)
        if exponent >= 8 { exponent -= 16 }
        var mantissa = Int(raw & 0x0FFF)
        if mantissa >= 2048 { mantissa -= 4096 }
        let value = Double(mantissa) * pow(10, Double(exponent))
        onWeightChanged?(pounds ? value * 453.59237 : value * 1000.0)
    }

    private func send(_ data: Data) {
        guard let connectedPeripheral, let commandCharacteristic else { return }
        let type: CBCharacteristicWriteType = commandCharacteristic.properties.contains(.writeWithoutResponse) ? .withoutResponse : .withResponse
        connectedPeripheral.writeValue(data, for: commandCharacteristic, type: type)
    }

    private func failConnection(_ message: String) {
        if let connectedPeripheral { failureDisconnectID = connectedPeripheral.identifier; centralManager?.cancelPeripheralConnection(connectedPeripheral) }
        clearConnection(); onError?(message)
    }

    private func reportBluetoothUnavailable(_ message: String) { stopScanning(); onError?(message) }
    private func clearConnection() { connectedPeripheral = nil; notifyCharacteristic = nil; commandCharacteristic = nil }
    private func modelName(for rawName: String) -> String {
        let name = rawName.lowercased()
        switch kind {
        case .felicita: return name.contains("arc") ? "Felicita Arc" : (name.contains("incline") ? "Felicita Incline" : "Felicita Scale")
        case .decent: return name.contains("half") ? "Half Decent Scale" : "Decent Scale"
        case .weightScaleService: return "Bluetooth Weight Scale"
        }
    }
}
