import SwiftUI

@main
struct CortadoApp: App {
    var body: some Scene {
        MenuBarExtra("Cortado", systemImage: "cup.and.saucer") {
            Text("Hello from Cortado")
            Divider()
            Button("Quit") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
        }
    }
}
