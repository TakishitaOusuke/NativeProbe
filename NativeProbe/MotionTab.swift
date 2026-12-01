import SwiftUI
import CoreMotion

struct MotionTab: View {
    @StateObject private var motion = MotionViewModel()

    var body: some View {
        NavigationStack {
            List {
                Section("加速度 (G)") {
                    valueRow("X", motion.accelX)
                    valueRow("Y", motion.accelY)
                    valueRow("Z", motion.accelZ)
                }

                Section("ジャイロ (rad/s)") {
                    valueRow("X", motion.gyroX)
                    valueRow("Y", motion.gyroY)
                    valueRow("Z", motion.gyroZ)
                }

                Section {
                    if motion.isRunning {
                        Button("停止", role: .destructive) {
                            motion.stop()
                        }
                    } else {
                        Button("計測開始") {
                            motion.start()
                        }
                    }
                    if let error = motion.errorMessage {
                        Text(error)
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle("センサー (CoreMotion)")
        }
        .onAppear {
            motion.start()
        }
        .onDisappear {
            motion.stop()
        }
    }

    private func valueRow(_ axis: String, _ value: Double) -> some View {
        HStack {
            Text(axis)
                .font(.body.monospacedDigit())
                .frame(width: 24, alignment: .leading)
            ProgressView(value: min(abs(value), 2.0), total: 2.0)
            Text(String(format: "%+.3f", value))
                .font(.body.monospacedDigit())
                .frame(width: 90, alignment: .trailing)
        }
    }
}

@MainActor
private final class MotionViewModel: ObservableObject {
    @Published var accelX: Double = 0
    @Published var accelY: Double = 0
    @Published var accelZ: Double = 0
    @Published var gyroX: Double = 0
    @Published var gyroY: Double = 0
    @Published var gyroZ: Double = 0
    @Published var isRunning: Bool = false
    @Published var errorMessage: String?

    private let manager = CMMotionManager()
    private let queue = OperationQueue()

    func start() {
        guard !isRunning else { return }
        errorMessage = nil

        // 約10Hz
        manager.accelerometerUpdateInterval = 0.1
        manager.gyroUpdateInterval = 0.1

        if manager.isAccelerometerAvailable {
            manager.startAccelerometerUpdates(to: queue) { [weak self] data, _ in
                guard let data else { return }
                let x = data.acceleration.x
                let y = data.acceleration.y
                let z = data.acceleration.z
                Task { @MainActor in
                    self?.accelX = x
                    self?.accelY = y
                    self?.accelZ = z
                }
            }
        } else {
            errorMessage = "加速度センサーが利用できません"
        }

        if manager.isGyroAvailable {
            manager.startGyroUpdates(to: queue) { [weak self] data, _ in
                guard let data else { return }
                let x = data.rotationRate.x
                let y = data.rotationRate.y
                let z = data.rotationRate.z
                Task { @MainActor in
                    self?.gyroX = x
                    self?.gyroY = y
                    self?.gyroZ = z
                }
            }
        } else {
            errorMessage = "ジャイロが利用できません"
        }

        isRunning = true
    }

    func stop() {
        manager.stopAccelerometerUpdates()
        manager.stopGyroUpdates()
        isRunning = false
    }
}
