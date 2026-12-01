import SwiftUI
import UIKit

struct DeviceTab: View {
    @State private var batteryLevel: Float = UIDevice.current.batteryLevel
    @State private var batteryState: UIDevice.BatteryState = UIDevice.current.batteryState

    private let refreshTimer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    private var machineIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        return mirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
    }

    private var storageInfo: (total: Int64, free: Int64)? {
        guard let attributes = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
              let total = attributes[.systemSize] as? NSNumber,
              let free = attributes[.systemFreeSize] as? NSNumber else {
            return nil
        }
        return (total.int64Value, free.int64Value)
    }

    private var batteryStateText: String {
        switch batteryState {
        case .charging: return "充電中"
        case .full: return "満充電"
        case .unplugged: return "バッテリー駆動中"
        default: return "不明"
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("デバイス") {
                    LabeledContent("モデル", value: UIDevice.current.model)
                    LabeledContent("機種ID", value: machineIdentifier)
                    LabeledContent("名前", value: UIDevice.current.name)
                    LabeledContent("OS", value: "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)")
                }

                Section("バッテリー") {
                    if batteryLevel >= 0 {
                        LabeledContent("残量", value: "\(Int(batteryLevel * 100))%")
                    } else {
                        LabeledContent("残量", value: "取得不可")
                    }
                    LabeledContent("状態", value: batteryStateText)
                }

                Section("ストレージ") {
                    if let storage = storageInfo {
                        LabeledContent("総容量", value: ByteCountFormatter.string(fromByteCount: storage.total, countStyle: .file))
                        LabeledContent("空き容量", value: ByteCountFormatter.string(fromByteCount: storage.free, countStyle: .file))
                        LabeledContent("使用量", value: ByteCountFormatter.string(fromByteCount: storage.total - storage.free, countStyle: .file))
                    } else {
                        Text("取得できませんでした")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("画面") {
                    let bounds = UIScreen.main.bounds
                    LabeledContent("解像度 (pt)", value: "\(Int(bounds.width)) × \(Int(bounds.height))")
                    LabeledContent("スケール", value: String(format: "%.1f", UIScreen.main.scale))
                }
            }
            .navigationTitle("デバイス情報")
        }
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            batteryLevel = UIDevice.current.batteryLevel
            batteryState = UIDevice.current.batteryState
        }
        .onReceive(refreshTimer) { _ in
            batteryLevel = UIDevice.current.batteryLevel
            batteryState = UIDevice.current.batteryState
        }
    }
}
