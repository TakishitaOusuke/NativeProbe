import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            DeviceTab()
                .tabItem {
                    Label("デバイス", systemImage: "ipad")
                }

            DrawTab()
                .tabItem {
                    Label("お絵描き", systemImage: "pencil.and.scribble")
                }

            MotionTab()
                .tabItem {
                    Label("センサー", systemImage: "gyroscope")
                }

            SpeechTab()
                .tabItem {
                    Label("音声認識", systemImage: "mic")
                }

            OCRTab()
                .tabItem {
                    Label("写真OCR", systemImage: "text.viewfinder")
                }

            TestTab()
                .tabItem {
                    Label("テスト", systemImage: "hand.tap")
                }
        }
    }
}

#Preview {
    ContentView()
}
