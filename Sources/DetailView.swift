import SwiftUI

struct DetailView: View {
    @EnvironmentObject var store: LibraryStore
    let theme: Theme

    @State private var showNewFolder = false
    @State private var newFolderName = ""
    @State private var newFolderParent = ""
    @State private var newFolderMovesSelection = false

    var body: some View {
        VStack(spacing: 0) {
            tabBar
            if let pid = store.activeTab, let plugin = store.plugin(pid) {
                content(plugin)
            } else {
                VStack(spacing: 8) {
                    Text("Pick a plugin from the sidebar")
                        .font(theme.font(14, .medium))
                        .foregroundColor(theme.text2)
                    Text("or press ⌘P to jump to one")
                        .font(theme.font(12))
                        .foregroundColor(theme.muted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(theme.window)
        .alert(newFolderParent.isEmpty ? "New Folder" : "New Folder in ~/\(newFolderParent)",
               isPresented: $showNewFolder) {
            TextField("Folder name", text: $newFolderName)
            Button("Create") {
                guard let pid = store.activeTab else { return }
                let ids = newFolderMovesSelection ? (store.selection[pid] ?? []) : []
                let parent = newFolderParent
                let name = newFolderName
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    store.createFolder(plugin: pid, parent: parent, name: name, moving: ids)
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(newFolderMovesSelection
                 ? "The selected presets will be moved into it."
                 : "Logic shows folders as submenus in the plugin’s settings menu.")
        }
    }

    // MARK: Tabs

    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(store.tabs, id: \.self) { pid in
                    let on = pid == store.activeTab
                    HStack(spacing: 8) {
                        Text(store.plugin(pid)?.name ?? pid)
                            .font(theme.font(13))
                            .foregroundColor(on ? theme.text : theme.text2)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .frame(maxWidth: 220, alignment: .leading)
                        Button { store.closeTab(pid) } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(theme.muted)
                                .frame(width: 16, height: 16)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help("Close tab (⌘W)")
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 36)
                    .background(on ? theme.window : Color.clear)
                    .overlay(alignment: .top) {
                        Rectangle().fill(on ? theme.highlight : Color.clear).frame(height: 2)
                    }
                    .overlay(alignment: .trailing) {
                        Rectangle().fill(theme.border).frame(width: 1)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { store.activeTab = pid }
                }
            }
        }
        .frame(height: 36)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.chrome)
        .overlay(alignment: .bottom) { Rectangle().fill(theme.border).frame(height: 1) }
    }

    // MARK: Plugin content

    private func content(_ plugin: Plugin) -> some View {
        let groups = store.groups(for: plugin.id)
        let selected = store.selection[plugin.id] ?? []
        var numbers: [String: Int] = [:]
        var n = 0
        for g in groups where !store.collapsedFolders.contains(g.id) {
            for p in g.presets { n += 1; numbers[p.id] = n }
        }
        let folderList = store.folders[plugin.id] ?? []
        let rowNumbers = numbers

        return VStack(spacing: 0) {
            header(plugin, selected: selected, folders: folderList)
            columnHeader
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(groups) { group in
                        groupHeader(group, plugin: plugin)
                        if !store.collapsedFolders.contains(group.id) {
                            if group.presets.isEmpty {
                                Text("Empty — move presets here with “Move to folder…”")
                                    .font(theme.font(12))
                                    .foregroundColor(theme.muted)
                                    .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
                                    .padding(.leading, 48)
                            }
                            ForEach(group.presets) { preset in
                                PresetRow(theme: theme, preset: preset, number: rowNumbers[preset.id] ?? 0)
                            }
                        }
                    }
                    if groups.isEmpty {
                        Text("No saved settings for \(plugin.name) yet")
                            .font(theme.font(13))
                            .foregroundColor(theme.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 40)
                            .padding(.leading, 12)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 16)
            }
        }
    }

    private func header(_ plugin: Plugin, selected: Set<String>, folders: [String]) -> some View {
        let total = store.count(plugin.id)
        let title = Text(theme.kind == .light ? "// " : "").foregroundColor(theme.muted)
            + Text(plugin.name).foregroundColor(theme.accent)
            + Text(" — ").foregroundColor(theme.muted)
            + Text("\(total)").foregroundColor(theme.purple)
            + Text(" settings").foregroundColor(theme.text2)
        let starred = store.isStarred(plugin.id)
        return VStack(alignment: .leading, spacing: 12) {
            // Row 1: star + plugin name
            HStack(spacing: 8) {
                Button { store.toggleStar(plugin: plugin.id) } label: {
                    Image(systemName: starred ? "star.fill" : "star")
                        .font(.system(size: 15))
                        .foregroundColor(starred ? theme.star : theme.zero)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(starred ? "Unstar \(plugin.name)" : "Star \(plugin.name)")
                title.font(theme.font(15)).lineLimit(1).truncationMode(.tail)
                Spacer(minLength: 0)
            }

            // Row 2: actions
            HStack(spacing: 8) {
                Menu {
                    Button("~ Root") { store.move(selected, plugin: plugin.id, toFolder: "") }
                    ForEach(folders, id: \.self) { folder in
                        Button("~/" + folder) { store.move(selected, plugin: plugin.id, toFolder: folder) }
                    }
                    Divider()
                    Button("New Folder…") {
                        newFolderParent = ""
                        newFolderName = ""
                        newFolderMovesSelection = true
                        showNewFolder = true
                    }
                } label: {
                    Text("Move to folder…").font(theme.font(12))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .disabled(selected.isEmpty)

                Button("New Folder") {
                    guard store.checkCanAddFolders(plugin: plugin.id) else { return }
                    newFolderParent = ""
                    newFolderName = ""
                    newFolderMovesSelection = false
                    showNewFolder = true
                }
                .buttonStyle(ThemedButtonStyle(theme: theme))
                .fixedSize()

                Button("Rename ↵") {
                    if let id = selected.first, let p = store.presets.first(where: { $0.id == id }) {
                        store.beginRename(p)
                    }
                }
                .buttonStyle(ThemedButtonStyle(theme: theme))
                .fixedSize()
                .disabled(selected.count != 1)

                Button("Reveal in Finder") { store.reveal(plugin: plugin.id) }
                    .buttonStyle(ThemedButtonStyle(theme: theme, color: theme.accent))
                    .fixedSize()

                Button("Move \(selected.count) to Trash") { store.trash(selected) }
                    .buttonStyle(ThemedButtonStyle(theme: theme, color: theme.danger, border: theme.danger))
                    .fixedSize()
                    .disabled(selected.isEmpty)

                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 14)
        .padding(.bottom, 12)
    }

    private var columnHeader: some View {
        HStack(spacing: 0) {
            Text("#").frame(width: 40, alignment: .trailing).padding(.trailing, 12)
            Spacer().frame(width: 26)
            Text("NAME").padding(.leading, 12)
            Spacer(minLength: 8)
            Text("MODIFIED").frame(width: 140, alignment: .leading)
        }
        .font(theme.font(11))
        .foregroundColor(theme.muted)
        .padding(.horizontal, 12)
        .padding(.bottom, 6)
        .overlay(alignment: .bottom) { Rectangle().fill(theme.border).frame(height: 1) }
        .padding(.horizontal, 22)
    }

    private func groupHeader(_ group: PresetGroup, plugin: Plugin) -> some View {
        let open = !store.collapsedFolders.contains(group.id)
        return Button {
            if open { store.collapsedFolders.insert(group.id) } else { store.collapsedFolders.remove(group.id) }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(theme.muted)
                    .rotationEffect(.degrees(open ? 0 : -90))
                    .frame(width: 10)
                if group.isRoot {
                    Text("~")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(theme.accent)
                        .frame(width: 16)
                } else {
                    Image(systemName: "folder.fill")
                        .font(.system(size: 13))
                        .foregroundColor(theme.folderIcon)
                        .frame(width: 16)
                }
                (group.isRoot
                    ? Text("Root").foregroundColor(theme.text).fontWeight(.medium)
                    : Text("~/").foregroundColor(theme.muted)
                        + Text(group.folder).foregroundColor(theme.text).fontWeight(.medium))
                    .font(theme.font(13))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .background(theme.folderHeader)
            .overlay(alignment: .bottom) { Rectangle().fill(theme.rowLine).frame(height: 1) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, 6)
        .help(group.isRoot ? "\(plugin.name) (root folder)" : "\(plugin.name)/\(group.folder)")
        .contextMenu {
            Button("New Subfolder…") {
                newFolderParent = group.folder
                newFolderName = ""
                newFolderMovesSelection = false
                showNewFolder = true
            }
            Button("Reveal in Finder") { store.revealFolder(plugin: plugin.id, folder: group.folder) }
        }
    }
}

struct PresetRow: View {
    @EnvironmentObject var store: LibraryStore
    let theme: Theme
    let preset: Preset
    let number: Int

    var body: some View {
        let checked = store.isSelected(preset)
        let isNew = Calendar.current.isDateInToday(preset.modified)
        HStack(spacing: 0) {
            Text("\(number)")
                .foregroundColor(theme.muted)
                .frame(width: 40, alignment: .trailing)
                .padding(.trailing, 12)
            Toggle("", isOn: Binding(get: { checked }, set: { _ in store.toggleSelect(preset) }))
                .toggleStyle(.checkbox)
                .labelsHidden()
                .frame(width: 26)

            Group {
                if store.renaming == preset.id {
                    RenameField(theme: theme)
                } else {
                    HStack(spacing: 10) {
                        Text(preset.name)
                            .foregroundColor(theme.text)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .help(preset.name + " — double-click to rename")
                            .onTapGesture(count: 2) { store.beginRename(preset) }
                        if isNew {
                            Text("NEW")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(RoundedRectangle(cornerRadius: 3).fill(theme.newBadge))
                        }
                    }
                }
            }
            .padding(.leading, 12)

            Spacer(minLength: 8)
            Text(DateText.format(preset.modified))
                .foregroundColor(theme.gold)
                .lineLimit(1)
                .frame(width: 140, alignment: .leading)
        }
        .font(theme.font(13))
        .padding(.horizontal, 12)
        .frame(height: 38)
        .background(isNew ? theme.newRow : (checked ? theme.selectedRow : Color.clear))
        .overlay(alignment: .bottom) { Rectangle().fill(theme.rowLine).frame(height: 1) }
    }
}

struct RenameField: View {
    @EnvironmentObject var store: LibraryStore
    let theme: Theme
    @FocusState private var focused: Bool

    var body: some View {
        TextField("New name", text: $store.renameText)
            .textFieldStyle(.roundedBorder)
            .font(theme.font(13))
            .frame(maxWidth: 360)
            .focused($focused)
            .onSubmit { store.commitRename() }
            .onAppear { DispatchQueue.main.async { focused = true } }
            .onChange(of: focused) { isFocused in
                if !isFocused && store.renaming != nil { store.commitRename() }
            }
    }
}
