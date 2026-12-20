import SwiftUI

@main
struct PaperReaderApp: App {
    @StateObject private var library = PaperLibrary()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(library)
                .tint(Palette.accent)
                .preferredColorScheme(.light)
        }
    }
}
