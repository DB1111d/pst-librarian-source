import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: LibraryStore
    @AppStorage("theme") private var themeRaw = "dark"
    @FocusState private var searchFocused: Bool

    private var theme: Theme { themeRaw == "dark" ? .dark : .light }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Rectangle().fill(theme.border).frame(height: 1)
            HSplitView {
                SidebarView(theme: theme)
                    .frame(minWidth: 220, idealWidth: 320, maxWidth: 560, maxHeight: .infinity)
                DetailView(theme: theme)
                    .frame(minWidth: 480, maxWidth: .infinity, maxHeight: .infinity)
            }
            .simultaneousGesture(TapGesture().onEnded {
                if store.gotoOpen || searchFocused { store.closeGoto() }
            })
            statusBar
        }
        .overlay(alignment: .top) {
            if store.gotoOpen && !store.query.isEmpty {
                GotoDropdown(theme: theme)
                    .padding(.top, 54)
                    .padding(.horizontal, 220)
            }
        }
        .background(theme.window)
        .preferredColorScheme(theme.kind == .dark ? .dark : .light)
        .frame(minWidth: 960, minHeight: 600)
        .onAppear { store.installKeyMonitor() }
        .onChange(of: store.focusSearchToken) { _ in searchFocused = true }
        .onChange(of: store.blurSearchToken) { _ in searchFocused = false }
        .onChange(of: searchFocused) { focused in
            if !focused {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    if !searchFocused { store.gotoOpen = false }
                }
            }
        }
        .alert("Something went wrong", isPresented: errorShown) {
            Button("OK") { store.lastError = nil }
        } message: {
            Text(store.lastError ?? "")
        }
    }

    private var errorShown: Binding<Bool> {
        Binding(get: { store.lastError != nil }, set: { if !$0 { store.lastError = nil } })
    }

    private var topBar: some View {
        HStack(spacing: 16) {
            Picker("Appearance", selection: $themeRaw) {
                Text("☀︎ Light").tag("light")
                Text("☾ Dark").tag("dark")
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 160)

            Spacer(minLength: 0)

            HStack(spacing: 0) {
                searchListMenu
                Rectangle().fill(theme.control).frame(width: 1)
                HStack(spacing: 10) {
                    TextField(store.focusedList.searchPrompt, text: $store.query)
                        .textFieldStyle(.plain)
                        .font(theme.font(13))
                        .foregroundColor(theme.text)
                        .focused($searchFocused)
                        .onSubmit {
                            store.openGotoSelection()
                            searchFocused = false
                        }
                    Text("⌘P")
                        .font(.system(size: 11))
                        .foregroundColor(theme.muted)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.control))
                }
                .padding(.horizontal, 12)
            }
            .frame(height: 34)
            .background(theme.window)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6)
                .stroke(searchFocused ? theme.accent : theme.control, lineWidth: 1))
            .frame(maxWidth: 640)

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                Circle().fill(theme.highlight).frame(width: 7, height: 7)
                Text(store.appsLabel)
                    .font(theme.font(12))
                    .foregroundColor(theme.text)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background(RoundedRectangle(cornerRadius: 6).fill(theme.pill))

            OpenHelpButton {
                Image(systemName: "questionmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(theme.text2)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(theme.pill))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Help (⌘?)")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(theme.chrome)
    }

    /// Left end of the search bar: which sidebar list is being searched.
    private var searchListMenu: some View {
        Menu {
            Picker("Search in", selection: Binding(get: { store.focusedList }, set: { store.searchIn($0) })) {
                ForEach(PluginList.allCases) { list in
                    Text(list.title).tag(list)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: 8) {
                Text(store.focusedList.title)
                    .font(theme.font(13, .medium))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundColor(theme.highlight)
            .padding(.horizontal, 12)
            .frame(maxHeight: .infinity)
            .background(theme.chrome)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize(horizontal: true, vertical: false)
        .help("Choose which list to search")
    }

    private var statusBar: some View {
        let pluginName = store.activeTab.flatMap { store.plugin($0)?.name }
        let selected = store.activeTab.map { store.selection[$0]?.count ?? 0 } ?? 0
        let summary: String = {
            if let note = store.statusNote { return note }
            guard let pid = store.activeTab, let name = pluginName else { return "No plugin open" }
            return "\(name) · \(store.count(pid)) settings · \(selected) selected"
        }()
        let path = (store.rootURL.path as NSString).abbreviatingWithTildeInPath + (pluginName.map { "/" + $0 } ?? "")
        return HStack(spacing: 14) {
            Text(summary).lineLimit(1)
            if !store.lastTrashed.isEmpty {
                Button("Undo") { store.undoTrash() }
                    .buttonStyle(.plain)
                    .foregroundColor(theme.highlight)
            }
            Spacer(minLength: 8)
            Text(path).lineLimit(1).truncationMode(.middle)
        }
        .font(theme.font(11))
        .foregroundColor(theme.text2)
        .padding(.horizontal, 16)
        .frame(height: 28)
        .background(theme.chrome)
        .overlay(alignment: .top) { Rectangle().fill(theme.border).frame(height: 1) }
    }
}
