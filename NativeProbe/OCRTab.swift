import SwiftUI
import PhotosUI
import Vision
import UIKit

struct OCRTab: View {
    @StateObject private var ocr = OCRViewModel()
    @State private var selectedItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                PhotosPicker(selection: $selectedItem, matching: .images, photoLibrary: .shared()) {
                    Label("写真を選ぶ", systemImage: "photo.on.rectangle.angled")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                if let image = ocr.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 260)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                if ocr.isRunning {
                    ProgressView("文字認識中…")
                }

                if let error = ocr.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.footnote)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                ScrollView {
                    Text(ocr.recognizedText.isEmpty ? "（認識した文字がここに出ます）" : ocr.recognizedText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding()
            .navigationTitle("写真OCR (Vision)")
        }
        .task(id: selectedItem) {
            guard let selectedItem else { return }
            await ocr.loadAndRecognize(item: selectedItem)
        }
    }
}

@MainActor
private final class OCRViewModel: ObservableObject {
    @Published var image: UIImage?
    @Published var recognizedText: String = ""
    @Published var isRunning: Bool = false
    @Published var errorMessage: String?

    func loadAndRecognize(item: PhotosPickerItem) async {
        errorMessage = nil
        recognizedText = ""
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let uiImage = UIImage(data: data) else {
                errorMessage = "画像を読み込めませんでした"
                return
            }
            image = uiImage
            await recognize(image: uiImage)
        } catch {
            errorMessage = "読み込みに失敗しました: \(error.localizedDescription)"
        }
    }

    private func recognize(image: UIImage) async {
        guard let cgImage = image.cgImage else {
            errorMessage = "画像の変換に失敗しました"
            return
        }
        isRunning = true
        defer { isRunning = false }

        let orientation = CGImagePropertyOrientation(image.imageOrientation)

        let text: String = await Task.detached(priority: .userInitiated) { () -> String in
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["ja-JP", "en-US"]
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
            do {
                try handler.perform([request])
            } catch {
                return ""
            }
            let lines = (request.results ?? [])
                .compactMap { $0.topCandidates(1).first?.string }
            return lines.joined(separator: "\n")
        }.value

        if text.isEmpty {
            errorMessage = "文字が検出されませんでした"
        } else {
            recognizedText = text
        }
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
