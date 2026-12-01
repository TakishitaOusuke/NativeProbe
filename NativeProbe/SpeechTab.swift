import SwiftUI
import Speech
import AVFoundation

struct SpeechTab: View {
    @StateObject private var speech = SpeechViewModel()

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text(speech.statusText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ScrollView {
                    Text(speech.transcript.isEmpty ? "（ここに認識結果が出ます）" : speech.transcript)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                if speech.isRecording {
                    Button(role: .destructive) {
                        speech.stop()
                    } label: {
                        Label("停止", systemImage: "stop.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button {
                        speech.start()
                    } label: {
                        Label("録音開始（日本語）", systemImage: "mic.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }

                if !speech.transcript.isEmpty {
                    Button("クリア") {
                        speech.clear()
                    }
                }
            }
            .padding()
            .navigationTitle("音声認識 (Speech)")
        }
        .onDisappear {
            speech.stop()
        }
    }
}

@MainActor
private final class SpeechViewModel: ObservableObject {
    @Published var transcript: String = ""
    @Published var isRecording: Bool = false
    @Published var statusText: String = "「録音開始」を押すと権限を確認します"

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ja-JP"))
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    func start() {
        guard !isRecording else { return }
        statusText = "権限を確認中…"

        SFSpeechRecognizer.requestAuthorization { [weak self] speechStatus in
            Task { @MainActor in
                guard let self else { return }
                guard speechStatus == .authorized else {
                    self.statusText = "音声認識が許可されていません（設定アプリで確認してください）"
                    return
                }
                AVAudioApplication.requestRecordPermission { granted in
                    Task { @MainActor in
                        guard granted else {
                            self.statusText = "マイクが許可されていません（設定アプリで確認してください）"
                            return
                        }
                        self.beginRecording()
                    }
                }
            }
        }
    }

    private func beginRecording() {
        guard let recognizer, recognizer.isAvailable else {
            statusText = "音声認識が現在利用できません"
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            statusText = "オーディオセッションの開始に失敗しました: \(error.localizedDescription)"
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        recognitionRequest = request

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                guard let self else { return }
                if let result {
                    self.transcript = result.bestTranscription.formattedString
                    if result.isFinal {
                        self.finish()
                    }
                }
                if error != nil {
                    if self.isRecording {
                        self.statusText = "認識が終了しました"
                    }
                    self.finish()
                }
            }
        }

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
            isRecording = true
            statusText = "聞き取り中… 話してください"
        } catch {
            statusText = "録音の開始に失敗しました: \(error.localizedDescription)"
            finish()
        }
    }

    func stop() {
        guard isRecording else { return }
        statusText = "停止しました"
        finish()
    }

    func clear() {
        transcript = ""
    }

    private func finish() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
