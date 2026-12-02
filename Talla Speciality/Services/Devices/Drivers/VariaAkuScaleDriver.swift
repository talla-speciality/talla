import Foundation
@preconcurrency import CoreBluetooth

/// Bluetooth support for Varia AKU Pro, AKU Mini, and AKU Micro scales.
///
/// The scale exposes the same FFF0/FFF1/FFF2 profile across the AKU range.
/// Weight notifications are compound frames beginning with 0xFA; this driver
/// intentionally consumes only the documented weight sub-frame and leaves
/// firmware-update concerns to Varia's companion app.
@MainActor
final class VariaAkuScaleDriver: NSObject, @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    struct Device: Equatable {
        let id: String
        let name: String
        let modelName: String
    }

    var onDevicesChanged: (([Device]) -> Void)?
    var onConnecting: ((String) -> Void)?
    var onConnected: ((String) -> Void)?
    var onDisconnected: (() -> Void)?
    var onError: ((String) -> Void)?
    var onTelemetry: ((Double, Double, Int) -> Void)?

    private static let serviceUUID = CBUUID(string: "FFF0")
    private static let notifyCharacteristicUUID = CBUUID(string: "FFF1")
    private static let commandCharacteristicUUID = CBUUID(string: "FFF2")

    private var centralManager: CBCentralManager?
    private var peripheralsByID: [String: CBPeripheral] = [:]
    private var devicesByID: [String: Device] = [:]
    private var connectedPeripheral: CBPeripheral?
    private var commandCharacteristic: CBCharacteristic?
    private var scanTask: Task<Void, Never>?
    private var shouldStartScanning = false
    private var failureDisconnectID: UUID?

    deinit { scanTask?.cancel() }

    func scan(duration: TimeInterval = 5) {
        scanTask?.cancel()
        peripheralsByID = [:]
        devicesByID = [:]
        onDevicesChanged?([])
        shouldStartScanning = true
        if centralManager == nil {
            centralManager = CBCentralManager(delegate: self, queue: .main)
        } else {
            beginScanningIfReady()
        }
        scanTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            self?.stopScanning()
        }
    }

    func stopScanning() {
        scanTask?.cancel()
        scanTask = nil
        shouldStartScanning = false
        centralManager?.stopScan()
    }

    func connect(to id: String) {
        guard let peripheral = peripheralsByID[id], let centralManager else {
            onError?("The Varia AKU scale is no longer available. Scan again.")
            return
        }
        stopScanning()
        connectedPeripheral = peripheral
        peripheral.delegate = self
        onConnecting?(devicesByID[id]?.name ?? "Varia AKU")
        centralManager.connect(peripheral)
    }

    func disconnect() {
        guard let connectedPeripheral else { return }
        centralManager?.cancelPeripheralConnection(connectedPeripheral)
    }

    func tare() { send(command: 0x82); onTelemetry?(0, 0, 0) }
    func startTimer() { send(command: 0x88) }
    func pauseTimer() { send(command: 0x89) }
    func stopTimer() { send(command: 0x8A, checksumOverride: 0x89) }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn: beginScanningIfReady()
        case .poweredOff: reportBluetoothUnavailable("Bluetooth is off. Turn it on to connect Varia AKU.")
        case .unauthorized: reportBluetoothUnavailable("Bluetooth access is required to connect Varia AKU.")
        case .unsupported: reportBluetoothUnavailable("This device does not support Bluetooth Low Energy.")
        default: break
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let advertisedName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let rawName = advertisedName ?? peripheral.name ?? ""
        let normalizedName = rawName.lowercased()
        guard normalizedName.contains("varia aku") || normalizedName.contains("aku mini") || normalizedName.contains("aku pro") || normalizedName.contains("aku micro") else { return }

        let id = peripheral.identifier.uuidString
        peripheralsByID[id] = peripheral
        devicesByID[id] = Device(id: id, name: displayName(for: rawName), modelName: modelName(for: rawName))
        onDevicesChanged?(sortedDevices)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([Self.serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        clearConnection()
        onError?(error?.localizedDescription ?? "Could not connect to Varia AKU.")
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        if failureDisconnectID == peripheral.identifier {
            failureDisconnectID = nil
            clearConnection()
            return
        }
        clearConnection()
        if let error { onError?("Varia AKU disconnected: \(error.localizedDescription)") } else { onDisconnected?() }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error { failConnection("Could not read Varia AKU services: \(error.localizedDescription)"); return }
        guard let service = peripheral.services?.first(where: { $0.uuid == Self.serviceUUID }) else {
            failConnection("This Varia device does not expose the supported AKU service.")
            return
        }
        peripheral.discoverCharacteristics([Self.notifyCharacteristicUUID, Self.commandCharacteristicUUID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        if let error { failConnection("Could not read Varia AKU controls: \(error.localizedDescription)"); return }
        let characteristics = service.characteristics ?? []
        guard let notify = characteristics.first(where: { $0.uuid == Self.notifyCharacteristicUUID }),
              let command = characteristics.first(where: { $0.uuid == Self.commandCharacteristicUUID }) else {
            failConnection("This Varia AKU uses an unsupported Bluetooth profile.")
            return
        }
        commandCharacteristic = command
        peripheral.setNotifyValue(true, for: notify)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard characteristic.uuid == Self.notifyCharacteristicUUID else { return }
        if let error { failConnection("Could not start Varia AKU live measurements: \(error.localizedDescription)"); return }
        guard characteristic.isNotifying else { failConnection("Varia AKU live measurements are unavailable."); return }
        let id = peripheral.identifier.uuidString
        onConnected?(devicesByID[id]?.name ?? displayName(for: peripheral.name ?? ""))
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, characteristic.uuid == Self.notifyCharacteristicUUID, let data = characteristic.value else { return }
        parse(data)
    }

    private var sortedDevices: [Device] {
        devicesByID.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func beginScanningIfReady() {
        guard shouldStartScanning, let centralManager, centralManager.state == .poweredOn else { return }
        centralManager.scanForPeripherals(withServices: [Self.serviceUUID], options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    }

    private func parse(_ data: Data) {
        let bytes = [UInt8](data)
        var index = 0
        while index + 5 < bytes.count {
            guard bytes[index] == 0xFA else { index += 1; continue }
            let subtype = bytes[index + 1]
            let length = Int(bytes[index + 2])
            let frameEnd = index + 3 + length + 1
            guard length >= 3, frameEnd <= bytes.count else { return }
            let frame = Array(bytes[index..<(frameEnd)])
            let checksum = frame.dropLast().dropFirst().reduce(UInt8(0), ^)
            guard checksum == frame.last else { index = frameEnd; continue }
            if subtype == 0x01, frame.count >= 7 {
                let status = frame[3]
                let sign = (status & 0x10) == 0 ? 1.0 : -1.0
                let raw = (Int(status & 0x0F) << 16) | (Int(frame[4]) << 8) | Int(frame[5])
                onTelemetry?(sign * Double(raw) / 100.0, 0, 0)
            }
            index = frameEnd
        }
    }

    private func send(command: UInt8, checksumOverride: UInt8? = nil) {
        guard let connectedPeripheral, let commandCharacteristic else { return }
        let checksum = checksumOverride ?? (command ^ 0x01 ^ 0x01)
        let data = Data([0xFA, command, 0x01, 0x01, checksum])
        let type: CBCharacteristicWriteType = commandCharacteristic.properties.contains(.writeWithoutResponse) ? .withoutResponse : .withResponse
        connectedPeripheral.writeValue(data, for: commandCharacteristic, type: type)
    }

    private func failConnection(_ message: String) {
        if let connectedPeripheral {
            failureDisconnectID = connectedPeripheral.identifier
            centralManager?.cancelPeripheralConnection(connectedPeripheral)
        }
        clearConnection()
        onError?(message)
    }

    private func reportBluetoothUnavailable(_ message: String) { stopScanning(); onError?(message) }

    private func clearConnection() { connectedPeripheral = nil; commandCharacteristic = nil }

    private func displayName(for rawName: String) -> String {
        let value = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Varia AKU" : value
    }

    private func modelName(for rawName: String) -> String {
        let name = rawName.lowercased()
        if name.contains("pro") { return "Varia AKU Pro" }
        if name.contains("micro") { return "Varia AKU Micro" }
        if name.contains("mini") { return "Varia AKU Mini" }
        return "Varia AKU"
    }
}
