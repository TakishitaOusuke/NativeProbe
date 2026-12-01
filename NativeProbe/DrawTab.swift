import SwiftUI
import PencilKit

struct DrawTab: View {
    @State private var canvasView = PKCanvasView()
    @State private var strokeCount: Int = 0
    @State private var isEraser: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                CanvasView(canvasView: canvasView, strokeCount: $strokeCount)
                    .background(Color.white)

                HStack(spacing: 16) {
                    Text("ストローク数: \(strokeCount)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Button(isEraser ? "ペンに切替" : "消しゴムに切替") {
                        isEraser.toggle()
                        applyTool()
                    }

                    Button("クリア", role: .destructive) {
                        canvasView.drawing = PKDrawing()
                        strokeCount = 0
                    }
                }
                .padding()
            }
            .navigationTitle("お絵描き (PencilKit)")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                applyTool()
            }
        }
    }

    private func applyTool() {
        if isEraser {
            canvasView.tool = PKEraserTool(.bitmap)
        } else {
            canvasView.tool = PKInkingTool(.pen, color: .black, width: 5)
        }
    }
}

private struct CanvasView: UIViewRepresentable {
    let canvasView: PKCanvasView
    @Binding var strokeCount: Int

    func makeCoordinator() -> Coordinator {
        Coordinator(strokeCount: $strokeCount)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.delegate = context.coordinator
        canvasView.drawingPolicy = .anyInput
        canvasView.backgroundColor = .white
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        @Binding var strokeCount: Int

        init(strokeCount: Binding<Int>) {
            _strokeCount = strokeCount
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            strokeCount = canvasView.drawing.strokes.count
        }
    }
}
