import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct PSTLibrarianApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = LibraryStore()

    var body: some Scene {
        WindowGroup(".pst Librarian") {
            ContentView()
                .environmentObject(store)
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Color.clear.frame(width: 1, height: 1)
                    }
                }
        }
        .windowToolbarStyle(.unified(showsTitle: true))
        .commands {
            CommandGroup(replacing: .newItem) { }
            CommandMenu("Go") {
                Button("Go to Plugin…   ⌘P") { store.requestSearchFocus() }
                Button("Close Tab   ⌘W") { store.closeActiveTab() }
                Divider()
                Button("Refresh") { store.scan() }
                    .keyboardShortcut("r", modifiers: .command)
                Button("Choose Settings Folder…") { store.chooseRoot() }
            }
            CommandGroup(replacing: .help) {
                OpenHelpButton { Text(".pst Librarian Help") }
                    .keyboardShortcut("?", modifiers: .command)
            }
        }

        Window(".pst Librarian Help", id: "help") {
            HelpView()
        }
        .defaultSize(width: 860, height: 620)
    }
}
