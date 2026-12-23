import SwiftUI
import AppKit

/// The Help window: opened from Help ▸ .pst Librarian Help (⌘?) or the ? button in the top bar.
struct HelpView: View {
    @AppStorage("theme") private var themeRaw = "dark"
    @State private var section: HelpSection = .start

    private var theme: Theme { themeRaw == "dark" ? .dark : .light }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle().fill(theme.border).frame(width: 1)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(section.title)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(theme.text)
                        .padding(.bottom, 4)
                    content(for: section)
                }
                .frame(maxWidth: 620, alignment: .leading)
                .padding(28)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .id(section)
            .background(theme.window)
        }
        .frame(minWidth: 760, idealWidth: 860, minHeight: 520, idealHeight: 620)
        .background(theme.window)
        .preferredColorScheme(theme.kind == .dark ? .dark : .light)
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("HELP")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(theme.muted)
                .padding(.horizontal, 10)
                .padding(.bottom, 6)
            ForEach(HelpSection.allCases) { item in
                Button { section = item } label: {
                    HStack(spacing: 8) {
                        Image(systemName: item.icon)
                            .frame(width: 18)
                            .foregroundColor(section == item ? theme.highlight : theme.muted)
                        Text(item.title)
                            .foregroundColor(theme.text)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .font(.system(size: 13))
                    .padding(.horizontal, 10)
                    .frame(height: 30)
                    .background(RoundedRectangle(cornerRadius: 6)
                        .fill(section == item ? theme.active : Color.clear))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(width: 220)
        .frame(maxHeight: .infinity)
        .background(theme.chrome)
    }

    // MARK: - Pages

    @ViewBuilder
    private func content(for section: HelpSection) -> some View {
        switch section {
        case .start:
            para("Logic Pro, GarageBand and MainStage save your own plugin settings as .pst files, in one folder per plugin:")
            code("~/Music/Audio Music Apps/Plug-In Settings")
            para(".pst Librarian reads that folder and shows every plugin on the left, even ones you haven’t saved a setting for yet. Pick a plugin to see all its saved settings on the right.")
            para("The label at the top right shows which apps were found: Logic Pro, GarageBand, or both. They share the same settings, so anything you tidy here shows up in both.")
            tip("If your settings live somewhere else, choose Go ▸ Choose Settings Folder… and pick that folder. The bottom bar always shows the folder in use.")

        case .find:
            para("Press ⌘P (or click the search box at the top) and type a few letters of a plugin’s name. You don’t need the whole word: “chv” finds ChromaVerb.")
            para("Search looks in one list at a time: Starred, Recently saved, Native or Third-party. The dropdown at the left of the search box shows which one, and the same tab is highlighted in color in the sidebar. To search another list, pick it in the dropdown or click its tab.")
            para("The first time you open the app, it searches Native. After that, it opens on the list you used last.")
            steps(["Use ↑ and ↓ to move through the matches.",
                   "Press Return to open the highlighted plugin.",
                   "Press Esc to close the list."])
            tip("Can’t find a plugin? It may be in another list. Third-party plugins don’t show up while you’re searching Native, for example.")
            para("You can also browse the sidebar. Its Native tab lists Apple’s own plugins and the Third-party tab lists the rest. The small arrow beside each pair of tabs collapses or expands that list.")

        case .tabs:
            para("Each plugin you open gets its own tab, like a code editor, so you can keep several open and flip between them.")
            steps(["⌘1 to ⌘8 jump to the first eight tabs, and ⌘9 jumps to the last one.",
                   "⌘W closes the current tab.",
                   "Click a tab to switch to it."])

        case .stars:
            para("Star the plugins you use most so they’re always close at hand. Click the ☆ next to a plugin’s name, or right-click it in the sidebar and choose Star Plugin.")
            para("Starred plugins appear in the ★ Starred tab at the top of the sidebar. The Recently saved tab next to it shows the last five plugins you saved settings for.")
            para("Settings you saved today have a green NEW badge.")

        case .folders:
            para("Folders let you group settings, for example ~/Dan or ~/Live. Logic and GarageBand show them as submenus in the plugin’s settings menu.")
            para("~ Root means the setting isn’t in a folder.")
            steps(["Tick the settings you want to move.",
                   "Click Move to folder… and pick a folder, or choose New Folder… to make one.",
                   "To make an empty folder, click New Folder. Right-click a folder’s header for New Subfolder… or Reveal in Finder."])
            tip("A plugin only gets a settings folder once you save a setting for it in Logic or GarageBand. Until then, .pst Librarian can’t add folders for that plugin and will tell you so.")

        case .rename:
            para("Double-click a setting’s name to rename it, or tick one setting and click Rename. Press Return to save the new name, or Esc to cancel.")
            para("The new name is what Logic and GarageBand show in their menus.")

        case .cleanup:
            para("Got “Guitar 1a”, “1b”, “1c” and only need the last one? Tick the old versions and click Move to Trash.")
            steps(["Settings go to the macOS Trash. Nothing is ever permanently deleted by this app.",
                   "Changed your mind? Click Undo in the bottom bar right away.",
                   "Later on, you can still put them back from the Trash in Finder."])

        case .shortcuts:
            shortcut("⌘P", "Search the list in focus")
            shortcut("↑ ↓", "Move through the plugin matches")
            shortcut("Return", "Open the highlighted plugin, or save a rename")
            shortcut("Esc", "Close the plugin list, or cancel a rename")
            shortcut("⌘1 – ⌘8", "Switch to tab 1 to 8")
            shortcut("⌘9", "Switch to the last tab")
            shortcut("⌘W", "Close the current tab")
            shortcut("⌘R", "Refresh the list")
            shortcut("⌘?", "Open this Help")

        case .trouble:
            question("My settings don’t show up.")
            para("Save a setting in Logic or GarageBand first. The list updates on its own when the folder changes; you can also press ⌘R. If your settings live somewhere else, use Go ▸ Choose Settings Folder….")
            question("Reveal in Finder or New Folder shows a message instead.")
            para("That plugin has no settings folder yet. Logic and GarageBand create it the first time you save one of your own settings for that plugin.")
            question("macOS won’t open the app the first time.")
            para("The beta isn’t notarized by Apple yet. Try to open the app once and close the warning. Then open System Settings ▸ Privacy & Security, scroll down to Security and click Open Anyway. The button goes away after about an hour; if it’s gone, try opening the app again. You only need to do this once.")
            question("Still stuck, or have an idea?")
            HStack(spacing: 0) {
                Text("Report it on the .pst Librarian ").foregroundColor(theme.text2)
                Link("GitHub page", destination: URL(string: "https://github.com/DB1111d/pst-librarian-source/issues")!)
                    .foregroundColor(theme.accent)
                Text(".").foregroundColor(theme.text2)
            }
            .font(.system(size: 14))
        }
    }

    // MARK: - Building blocks

    private func para(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14))
            .foregroundColor(theme.text2)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
    }

    private func code(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, design: .monospaced))
            .foregroundColor(theme.text)
            .textSelection(.enabled)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 6).fill(theme.chrome))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(theme.border))
    }

    private func steps(_ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { pair in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(pair.offset + 1)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(theme.highlight)
                        .frame(width: 16, alignment: .trailing)
                    Text(pair.element)
                        .font(.system(size: 14))
                        .foregroundColor(theme.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func tip(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "lightbulb")
                .foregroundColor(theme.gold)
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(theme.text2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8).fill(theme.folderHeader))
    }

    private func question(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(theme.text)
            .padding(.top, 6)
    }

    private func shortcut(_ keys: String, _ what: String) -> some View {
        HStack(spacing: 14) {
            Text(keys)
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(theme.text)
                .padding(.horizontal, 8)
                .frame(minWidth: 84, minHeight: 26)
                .background(RoundedRectangle(cornerRadius: 5).fill(theme.chrome))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(theme.control))
            Text(what)
                .font(.system(size: 14))
                .foregroundColor(theme.text2)
            Spacer(minLength: 0)
        }
    }
}

enum HelpSection: String, CaseIterable, Identifiable {
    case start, find, tabs, stars, folders, rename, cleanup, shortcuts, trouble
    var id: String { rawValue }

    var title: String {
        switch self {
        case .start: return "Getting started"
        case .find: return "Finding a plugin"
        case .tabs: return "Tabs"
        case .stars: return "Starred and recent"
        case .folders: return "Folders"
        case .rename: return "Renaming"
        case .cleanup: return "Clearing out old versions"
        case .shortcuts: return "Keyboard shortcuts"
        case .trouble: return "Troubleshooting"
        }
    }

    var icon: String {
        switch self {
        case .start: return "sparkles"
        case .find: return "magnifyingglass"
        case .tabs: return "rectangle.stack"
        case .stars: return "star"
        case .folders: return "folder"
        case .rename: return "pencil"
        case .cleanup: return "trash"
        case .shortcuts: return "command"
        case .trouble: return "questionmark.circle"
        }
    }
}

/// A button that opens the Help window (used in the Help menu and the top bar).
struct OpenHelpButton<Label: View>: View {
    @Environment(\.openWindow) private var openWindow
    let label: () -> Label

    var body: some View {
        Button { openWindow(id: "help") } label: { label() }
    }
}
