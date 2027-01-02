import SwiftUI

@main
struct HocDanApp: App {
    var body: some Scene {
        WindowGroup {
            PianoWebView()
                .ignoresSafeArea()
        }
    }
}
