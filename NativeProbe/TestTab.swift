import SwiftUI
import UIKit
import UserNotifications

struct TestTab: View {
    @State private var notificationStatus: String = "未確認"

    var body: some View {
        NavigationStack {
            List {
                Section("ハプティクス") {
                    Button("インパクト: 軽い") {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                    Button("インパクト: 普通") {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    }
                    Button("インパクト: 強い") {
                        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    }
                    Button("通知フィードバック: 成功") {
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                    }
                    Button("通知フィードバック: 警告") {
                        UINotificationFeedbackGenerator().notificationOccurred(.warning)
                    }
                    Button("通知フィードバック: エラー") {
                        UINotificationFeedbackGenerator().notificationOccurred(.error)
                    }
                    Button("選択フィードバック") {
                        UISelectionFeedbackGenerator().selectionChanged()
                    }
                }

                Section("ローカル通知") {
                    Button("通知の許可をリクエスト") {
                        requestNotificationPermission()
                    }
                    Button("5秒後にテスト通知を送る") {
                        scheduleTestNotification()
                    }
                    LabeledContent("状態", value: notificationStatus)
                    Text("アプリをバックグラウンドにすると通知が見やすいです。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("テスト")
        }
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            DispatchQueue.main.async {
                if let error {
                    notificationStatus = "エラー: \(error.localizedDescription)"
                } else {
                    notificationStatus = granted ? "許可されました" : "許可されませんでした"
                }
            }
        }
    }

    private func scheduleTestNotification() {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            DispatchQueue.main.async {
                guard settings.authorizationStatus == .authorized else {
                    notificationStatus = "先に通知の許可をリクエストしてください"
                    return
                }
                let content = UNMutableNotificationContent()
                content.title = "NativeProbe"
                content.body = "ローカル通知のテストです。"
                content.sound = .default

                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
                let request = UNNotificationRequest(
                    identifier: "nativeprobe.test.\(UUID().uuidString)",
                    content: content,
                    trigger: trigger
                )
                center.add(request) { error in
                    DispatchQueue.main.async {
                        if let error {
                            notificationStatus = "予約に失敗: \(error.localizedDescription)"
                        } else {
                            notificationStatus = "5秒後に通知します"
                        }
                    }
                }
            }
        }
    }
}
