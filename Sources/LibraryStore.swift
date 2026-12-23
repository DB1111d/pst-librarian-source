import SwiftUI
import AppKit

/// Everything the app knows: plugins, presets, tabs, stars and the actions on files.
/// All work happens on the main thread.
final class LibraryStore: ObservableObject {
    // Library contents
    @Published var plugins: [Plugin] = []
    @Published var presets: [Preset] = []
    @Published var folders: [String: [String]] = [:]     // plugin -> subfolder paths (empty ones included)
    @Published var counts: [String: Int] = [:]
    @Published var rootMissing = false
    @Published var lastError: String?

    // Tabs
    @Published var tabs: [String] = [] { didSet { saveTabs() } }
    @Published var activeTab: String? { didSet { saveTabs() } }

    // Per-plugin selection and folded folders
    @Published var selection: [String: Set<String>] = [:]
    @Published var collapsedFolders: Set<String> = []

    // Starred plugins (kept by the app, Logic has no favourites)
    @Published var starredPlugins: Set<String> = [] {
        didSet { UserDefaults.standard.set(Array(starredPlugins), forKey: "starredPlugins") }
    }

    // Sidebar
    @Published var quickTab = 0          // 0 Starred, 1 Recently saved
    @Published var libTab = 0            // 0 Native, 1 Third-party
    @Published var quickCollapsed = false
    @Published var libCollapsed = false

    /// The sidebar list in focus, which is also the one search looks in. Native the first time the app is opened.
    @Published private(set) var focusedList: PluginList = .native {
        didSet { UserDefaults.standard.set(focusedList.rawValue, forKey: "focusedList") }
    }

    // Goto Anything
    @Published var query = "" {
        didSet {
            gotoIndex = 0
            gotoOpen = !query.isEmpty
        }
    }
    @Published var gotoOpen = false
    @Published var gotoIndex = 0
    @Published var focusSearchToken = 0
    @Published var blurSearchToken = 0

    // Rename / trash
    @Published var renaming: String?
    @Published var renameText = ""
    @Published var lastTrashed: [TrashedItem] = []
    @Published var statusNote: String?

    let appsLabel: String
    let hasLogic: Bool
    let hasGarageBand: Bool
    private var watcher: FolderWatcher?
    private var keyMonitor: Any?

    static let defaultRoot = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Music/Audio Music Apps/Plug-In Settings")

    var rootURL: URL {
        if let custom = UserDefaults.standard.string(forKey: "rootPath"), !custom.isEmpty {
            return URL(fileURLWithPath: custom)
        }
        return Self.defaultRoot
    }

    init() {
        let fm = FileManager.default
        hasLogic = ["/Applications/Logic Pro.app", "/Applications/Logic Pro X.app"]
            .contains { fm.fileExists(atPath: $0) }
        hasGarageBand = fm.fileExists(atPath: "/Applications/GarageBand.app")
        appsLabel = Self.detectApps()
        starredPlugins = Set(UserDefaults.standard.stringArray(forKey: "starredPlugins") ?? [])
        // Read both before setting either: setting `tabs` saves the tab state, which would clear the saved active tab
        let savedTab = UserDefaults.standard.string(forKey: "activeTab")
        tabs = UserDefaults.standard.stringArray(forKey: "tabs") ?? []
        activeTab = savedTab
        focus(on: UserDefaults.standard.string(forKey: "focusedList").flatMap { PluginList(rawValue: $0) } ?? .native)
        scan()
        startWatching()
    }

    // MARK: - Scanning

    func pluginDir(_ pid: String) -> URL {
        rootURL.appendingPathComponent(pid).resolvingSymlinksInPath()
    }

    func scan() {
        let fm = FileManager.default
        let root = rootURL.resolvingSymlinksInPath()
        var isDir: ObjCBool = false
        let missing = !(fm.fileExists(atPath: root.path, isDirectory: &isDir) && isDir.boolValue)
        if missing != rootMissing {
            rootMissing = missing
            // Watch the folder itself once it exists, or its nearest parent until then
            DispatchQueue.main.async { [weak self] in self?.startWatching() }
        }

        let makers = Self.loadAudioUnitMakers()
        let keys: [URLResourceKey] = [.isDirectoryKey, .contentModificationDateKey]
        var found: [Plugin] = []
        var allPresets: [Preset] = []
        var folderMap: [String: [String]] = [:]
        var countMap: [String: Int] = [:]

        let entries = missing ? [] : ((try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: keys,
                                                     options: [.skipsHiddenFiles])) ?? [])
        for entry in entries {
            let dir = entry.resolvingSymlinksInPath()
            var entryIsDir: ObjCBool = false
            guard fm.fileExists(atPath: dir.path, isDirectory: &entryIsDir), entryIsDir.boolValue else { continue }
            let pid = entry.lastPathComponent
            found.append(Plugin(id: pid, name: pid, maker: makers[pid.lowercased()]?.maker))

            var subfolders: [String] = []
            if let walker = fm.enumerator(at: dir, includingPropertiesForKeys: keys,
                                          options: [.skipsHiddenFiles, .skipsPackageDescendants]) {
                for case let url as URL in walker {
                    let values = try? url.resourceValues(forKeys: Set(keys))
                    let rel = Self.relative(url, to: dir)
                    if values?.isDirectory == true {
                        subfolders.append(rel)
                        continue
                    }
                    guard url.pathExtension.lowercased() == "pst" else { continue }
                    let folder = (rel as NSString).deletingLastPathComponent
                    allPresets.append(Preset(
                        id: pid + "/" + rel,
                        url: url,
                        name: url.deletingPathExtension().lastPathComponent,
                        pluginID: pid,
                        folder: folder,
                        modified: values?.contentModificationDate ?? .distantPast))
                    countMap[pid, default: 0] += 1
                }
            }
            folderMap[pid] = subfolders.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        }

        // Installed third-party plugins with no saved settings yet
        var existing = Set(found.map { $0.id.lowercased() })
        for (key, info) in makers where !existing.contains(key) {
            found.append(Plugin(id: info.name, name: info.name, maker: info.maker))
            existing.insert(key)
        }

        // Apple's own plugins, saved settings or not
        let builtIns = (!hasLogic && hasGarageBand)
            ? BuiltInPlugins.logic.filter { BuiltInPlugins.garageBand.contains($0) }
            : BuiltInPlugins.logic
        for name in builtIns where !existing.contains(name.lowercased()) {
            found.append(Plugin(id: name, name: name, maker: nil))
            existing.insert(name.lowercased())
        }

        plugins = found.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        presets = allPresets
        folders = folderMap
        counts = countMap

        let validIDs = Set(allPresets.map { $0.id })
        for (pid, ids) in selection {
            selection[pid] = ids.intersection(validIDs)
        }
        let pluginIDs = Set(plugins.map { $0.id })
        let keptTabs = tabs.filter { pluginIDs.contains($0) }
        if keptTabs != tabs { tabs = keptTabs }
        if let active = activeTab, !tabs.contains(active) { activeTab = tabs.first }
        if activeTab == nil { activeTab = tabs.first }
    }

    static func relative(_ url: URL, to base: URL) -> String {
        let b = base.standardizedFileURL.path
        let p = url.standardizedFileURL.path
        if p.hasPrefix(b + "/") { return String(p.dropFirst(b.count + 1)) }
        return url.lastPathComponent
    }

    /// Reads installed Audio Units so third-party plugins (and their makers) are known for sure.
    static func loadAudioUnitMakers() -> [String: (name: String, maker: String)] {
        var out: [String: (name: String, maker: String)] = [:]
        let fm = FileManager.default
        let dirs = [
            URL(fileURLWithPath: "/Library/Audio/Plug-Ins/Components"),
            fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Audio/Plug-Ins/Components")
        ]
        for dir in dirs {
            let components = (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
            for component in components where component.pathExtension == "component" {
                let plist = component.appendingPathComponent("Contents/Info.plist")
                guard let dict = NSDictionary(contentsOf: plist) as? [String: Any],
                      let list = dict["AudioComponents"] as? [[String: Any]] else { continue }
                for entry in list {
                    guard let full = entry["name"] as? String else { continue }
                    let parts = full.components(separatedBy: ":")
                    guard parts.count >= 2 else { continue }
                    let maker = parts[0].trimmingCharacters(in: .whitespaces)
                    let name = parts.dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
                    if maker.isEmpty || name.isEmpty || maker.lowercased() == "apple" { continue }
                    out[name.lowercased()] = (name, maker)
                }
            }
        }
        return out
    }

    static func detectApps() -> String {
        let fm = FileManager.default
        let logic = ["/Applications/Logic Pro.app", "/Applications/Logic Pro X.app"]
            .contains { fm.fileExists(atPath: $0) }
        let garageBand = fm.fileExists(atPath: "/Applications/GarageBand.app")
        switch (logic, garageBand) {
        case (true, true): return "Logic Pro / GarageBand"
        case (true, false): return "Logic Pro"
        case (false, true): return "GarageBand"
        default: return "Logic / GarageBand not found"
        }
    }

    func startWatching() {
        watcher = nil
        var target = rootURL.resolvingSymlinksInPath()
        while !FileManager.default.fileExists(atPath: target.path) && target.path != "/" {
            target = target.deletingLastPathComponent()
        }
        watcher = FolderWatcher(path: target.path) { [weak self] in self?.scan() }
    }

    func chooseRoot() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Use This Folder"
        panel.message = "Choose your Plug-In Settings folder"
        panel.directoryURL = Self.defaultRoot.deletingLastPathComponent()
        if panel.runModal() == .OK, let url = panel.url {
            UserDefaults.standard.set(url.path, forKey: "rootPath")
            scan()
            startWatching()
        }
    }

    // MARK: - Lookups

    func plugin(_ id: String) -> Plugin? { plugins.first { $0.id == id } }
    func count(_ id: String) -> Int { counts[id] ?? 0 }
    private func name(_ id: String) -> String { plugin(id)?.name ?? id }

    var nativeItems: [SidebarItem] {
        plugins.filter { !$0.isThirdParty }.map {
            SidebarItem(id: $0.id, name: $0.name, count: count($0.id), tip: $0.name)
        }
    }

    var thirdPartyItems: [SidebarItem] {
        plugins.filter { $0.isThirdParty }.map {
            SidebarItem(id: $0.id, name: $0.name, count: count($0.id), tip: "\($0.name) · \($0.maker ?? "")")
        }
    }

    var starredItems: [SidebarItem] {
        plugins.filter { starredPlugins.contains($0.id) }.map {
            SidebarItem(id: $0.id, name: $0.name, count: count($0.id), tip: $0.name)
        }
    }

    func isStarred(_ pid: String) -> Bool { starredPlugins.contains(pid) }

    func toggleStar(plugin pid: String) {
        if starredPlugins.contains(pid) { starredPlugins.remove(pid) } else { starredPlugins.insert(pid) }
    }

    var recentItems: [SidebarItem] {
        var latest: [String: Date] = [:]
        for p in presets where p.modified > (latest[p.pluginID] ?? .distantPast) {
            latest[p.pluginID] = p.modified
        }
        return latest.sorted { $0.value > $1.value }.prefix(5).map { pair in
            SidebarItem(id: pair.key, name: name(pair.key), count: count(pair.key),
                        tip: "\(name(pair.key)) · last saved \(DateText.format(pair.value).lowercased())")
        }
    }

    func groups(for pid: String) -> [PresetGroup] {
        let list = presets.filter { $0.pluginID == pid }
        let byName: (Preset, Preset) -> Bool = { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        var out: [PresetGroup] = []
        let rootItems = list.filter { $0.folder.isEmpty }.sorted(by: byName)
        if !rootItems.isEmpty {
            out.append(PresetGroup(id: pid + "/", folder: "", presets: rootItems))
        }
        for folder in folders[pid] ?? [] {
            out.append(PresetGroup(id: pid + "/" + folder, folder: folder,
                                   presets: list.filter { $0.folder == folder }.sorted(by: byName)))
        }
        return out
    }

    // MARK: - Tabs

    func open(_ pid: String) {
        if !tabs.contains(pid) { tabs.append(pid) }
        activeTab = pid
        if let p = plugin(pid) {
            libTab = p.isThirdParty ? 1 : 0
            libCollapsed = false
            // Keep the focus on the list that's showing if it was on Native or Third-party
            if focusedList == .native || focusedList == .thirdParty {
                focusedList = p.isThirdParty ? .thirdParty : .native
            }
        }
        statusNote = nil
    }

    func closeTab(_ pid: String) {
        guard let index = tabs.firstIndex(of: pid) else { return }
        tabs.remove(at: index)
        if activeTab == pid {
            activeTab = tabs.isEmpty ? nil : tabs[min(index, tabs.count - 1)]
        }
    }

    func closeActiveTab() {
        if let active = activeTab { closeTab(active) }
    }

    func selectTab(number: Int) {
        guard !tabs.isEmpty else { return }
        if number == 9 { activeTab = tabs.last; return }
        if number - 1 < tabs.count { activeTab = tabs[number - 1] }
    }

    private func saveTabs() {
        UserDefaults.standard.set(tabs, forKey: "tabs")
        UserDefaults.standard.set(activeTab, forKey: "activeTab")
    }

    // MARK: - Goto Anything

    /// Puts a sidebar list in focus and shows its tab.
    func focus(on list: PluginList) {
        focusedList = list
        gotoIndex = 0
        switch list {
        case .starred: quickTab = 0
        case .recent: quickTab = 1
        case .native: libTab = 0
        case .thirdParty: libTab = 1
        }
    }

    /// Picked from the search bar's dropdown: also unfolds the list and goes back to typing.
    func searchIn(_ list: PluginList) {
        focus(on: list)
        if list == .starred || list == .recent { quickCollapsed = false } else { libCollapsed = false }
        gotoOpen = !query.isEmpty
        requestSearchFocus()
    }

    private var searchablePlugins: [Plugin] {
        switch focusedList {
        case .starred: return plugins.filter { starredPlugins.contains($0.id) }
        case .recent:
            let recent = Set(recentItems.map { $0.id })
            return plugins.filter { recent.contains($0.id) }
        case .native: return plugins.filter { !$0.isThirdParty }
        case .thirdParty: return plugins.filter { $0.isThirdParty }
        }
    }

    var gotoMatches: [GotoItem] {
        searchablePlugins.compactMap { p in fuzzyMatch(p.name, query).map { GotoItem(plugin: p, match: $0) } }
            .sorted { a, b in
                if a.match.score != b.match.score { return a.match.score > b.match.score }
                return a.plugin.name.localizedStandardCompare(b.plugin.name) == .orderedAscending
            }
    }

    func requestSearchFocus() {
        focusSearchToken += 1
    }

    func openGotoSelection() {
        let matches = gotoMatches
        guard !matches.isEmpty else { return }
        open(matches[min(gotoIndex, matches.count - 1)].plugin.id)
        closeGoto()
    }

    func closeGoto() {
        gotoOpen = false
        query = ""
        gotoIndex = 0
        gotoOpen = false
        blurSearchToken += 1
    }

    // MARK: - Keyboard

    func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            return self.handleKey(event)
        }
    }

    private func handleKey(_ event: NSEvent) -> NSEvent? {
        if event.window?.title == ".pst Librarian Help" { return event }
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags == .command, let chars = event.charactersIgnoringModifiers?.lowercased() {
            if chars == "p" { requestSearchFocus(); return nil }
            if chars == "w" {
                if activeTab != nil { closeActiveTab(); return nil }
                return event
            }
            if let digit = Int(chars), (1...9).contains(digit) { selectTab(number: digit); return nil }
        }
        if gotoOpen && !query.isEmpty {
            switch event.keyCode {
            case 125: // down
                gotoIndex = min(gotoIndex + 1, max(gotoMatches.count - 1, 0)); return nil
            case 126: // up
                gotoIndex = max(gotoIndex - 1, 0); return nil
            case 53:  // escape
                closeGoto(); return nil
            default: break
            }
        }
        if renaming != nil && event.keyCode == 53 {
            renaming = nil
            return nil
        }
        return event
    }

    // MARK: - Selection and stars

    func isSelected(_ p: Preset) -> Bool { selection[p.pluginID]?.contains(p.id) ?? false }

    func toggleSelect(_ p: Preset) {
        var set = selection[p.pluginID] ?? []
        if set.contains(p.id) { set.remove(p.id) } else { set.insert(p.id) }
        selection[p.pluginID] = set
        statusNote = nil
    }


    // MARK: - File actions (only ever rename, move, or move to Trash)

    func beginRename(_ p: Preset) {
        renaming = p.id
        renameText = p.name
    }

    func commitRename() {
        guard let id = renaming, let p = presets.first(where: { $0.id == id }) else {
            renaming = nil
            return
        }
        renaming = nil
        let newName = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !newName.isEmpty, newName != p.name else { return }
        guard !newName.contains("/"), !newName.contains(":") else {
            lastError = "Preset names can’t contain / or :"
            return
        }
        let fm = FileManager.default
        let dest = p.url.deletingLastPathComponent().appendingPathComponent(newName + ".pst")
        let caseOnly = dest.path.lowercased() == p.url.path.lowercased()
        if fm.fileExists(atPath: dest.path) && !caseOnly {
            lastError = "A preset called “\(newName)” already exists in this folder."
            return
        }
        do {
            if caseOnly {
                let temp = p.url.deletingLastPathComponent()
                    .appendingPathComponent(".rename-\(UUID().uuidString).pst")
                try fm.moveItem(at: p.url, to: temp)
                try fm.moveItem(at: temp, to: dest)
            } else {
                try fm.moveItem(at: p.url, to: dest)
            }
        } catch {
            lastError = "Couldn’t rename “\(p.name)”: \(error.localizedDescription)"
        }
        scan()
    }

    func move(_ ids: Set<String>, plugin pid: String, toFolder folder: String) {
        let fm = FileManager.default
        let dir = folder.isEmpty ? pluginDir(pid) : pluginDir(pid).appendingPathComponent(folder)
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        } catch {
            lastError = "Couldn’t create the folder: \(error.localizedDescription)"
            return
        }
        var skipped: [String] = []
        var moved = 0
        for p in presets where ids.contains(p.id) {
            let dest = dir.appendingPathComponent(p.url.lastPathComponent)
            if dest.standardizedFileURL.path == p.url.standardizedFileURL.path { continue }
            if fm.fileExists(atPath: dest.path) { skipped.append(p.name); continue }
            do {
                try fm.moveItem(at: p.url, to: dest)
                moved += 1
            } catch {
                skipped.append(p.name)
            }
        }
        selection[pid] = []
        if !skipped.isEmpty {
            lastError = "These weren’t moved because a preset with the same name is already there, or they couldn’t be moved: "
                + skipped.joined(separator: ", ")
        }
        statusNote = moved > 0 ? "Moved \(moved) into \(folder.isEmpty ? "~ Root" : "~/" + folder)" : nil
        scan()
    }

    func createFolder(plugin pid: String, parent: String, name: String, moving ids: Set<String>) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        guard !clean.contains("/"), !clean.contains(":"), !clean.hasPrefix(".") else {
            lastError = "Folder names can’t contain / or : or start with a dot."
            return
        }
        guard checkCanAddFolders(plugin: pid) else { return }
        let rel = parent.isEmpty ? clean : parent + "/" + clean
        if ids.isEmpty {
            do {
                try FileManager.default.createDirectory(at: pluginDir(pid).appendingPathComponent(rel),
                                                        withIntermediateDirectories: true)
            } catch {
                lastError = "Couldn’t create the folder: \(error.localizedDescription)"
            }
            scan()
        } else {
            move(ids, plugin: pid, toFolder: rel)
        }
    }

    /// True if the plugin already has its own folder. Otherwise shows a message and returns false.
    @discardableResult
    func checkCanAddFolders(plugin pid: String) -> Bool {
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: pluginDir(pid).path, isDirectory: &isDir), isDir.boolValue {
            return true
        }
        let pluginName = plugin(pid)?.name ?? pid
        lastError = "Save a setting for \(pluginName) in GarageBand or Logic first, then you can add folders here."
        return false
    }

    func trash(_ ids: Set<String>) {
        var done: [TrashedItem] = []
        var failed: [String] = []
        for p in presets where ids.contains(p.id) {
            do {
                var result: NSURL?
                try FileManager.default.trashItem(at: p.url, resultingItemURL: &result)
                if let trashed = result as URL? {
                    done.append(TrashedItem(original: p.url, trashed: trashed))
                }
            } catch {
                failed.append(p.name)
            }
        }
        for pid in Set(presets.filter { ids.contains($0.id) }.map { $0.pluginID }) {
            selection[pid] = []
        }
        lastTrashed = done
        statusNote = done.isEmpty ? nil : "Moved \(done.count) to Trash"
        if !failed.isEmpty { lastError = "Couldn’t move to Trash: " + failed.joined(separator: ", ") }
        scan()
    }

    func undoTrash() {
        let fm = FileManager.default
        var failed: [String] = []
        for item in lastTrashed {
            do {
                try fm.createDirectory(at: item.original.deletingLastPathComponent(),
                                       withIntermediateDirectories: true)
                try fm.moveItem(at: item.trashed, to: item.original)
            } catch {
                failed.append(item.original.deletingPathExtension().lastPathComponent)
            }
        }
        lastTrashed = []
        statusNote = failed.isEmpty ? "Restored from Trash" : nil
        if !failed.isEmpty { lastError = "Couldn’t restore: " + failed.joined(separator: ", ") }
        scan()
    }

    func reveal(plugin pid: String) {
        let selected = presets.filter { selection[pid]?.contains($0.id) ?? false }.map { $0.url }
        if selected.isEmpty {
            revealFolder(plugin: pid, folder: "")
        } else {
            NSWorkspace.shared.activateFileViewerSelecting(selected)
        }
    }

    /// Opens the folder in Finder. Never creates anything: if there's no folder yet, says so.
    func revealFolder(plugin pid: String, folder: String) {
        let dir = folder.isEmpty ? pluginDir(pid) : pluginDir(pid).appendingPathComponent(folder)
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: dir.path, isDirectory: &isDir), isDir.boolValue else {
            let pluginName = plugin(pid)?.name ?? pid
            lastError = "There’s no folder for \(pluginName) yet. GarageBand and Logic create it the first time you save one of your own settings for this plugin."
            return
        }
        NSWorkspace.shared.open(dir)
    }
}
