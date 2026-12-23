import Foundation

struct Plugin: Identifiable, Hashable {
    let id: String          // folder name inside Plug-In Settings
    let name: String
    let maker: String?      // set for third-party Audio Units
    var isThirdParty: Bool { maker != nil }
}

struct Preset: Identifiable, Hashable {
    let id: String          // "<plugin>/<path inside plugin folder>"
    let url: URL
    let name: String
    let pluginID: String
    let folder: String      // path inside the plugin folder, "" = root
    let modified: Date
}

struct PresetGroup: Identifiable {
    let id: String
    let folder: String
    let presets: [Preset]
    var isRoot: Bool { folder.isEmpty }
}

struct SidebarItem: Identifiable {
    let id: String
    let name: String
    let count: Int
    let tip: String
}

/// The four plugin lists in the sidebar. Search looks only in the one in focus.
enum PluginList: String, CaseIterable, Identifiable {
    case starred, recent, native, thirdParty
    var id: String { rawValue }

    var title: String {
        switch self {
        case .starred: return "Starred"
        case .recent: return "Recently saved"
        case .native: return "Native"
        case .thirdParty: return "Third-party"
        }
    }

    var searchPrompt: String { "Search \(title.lowercased()) plugins…" }
}

struct TrashedItem {
    let original: URL
    let trashed: URL
}

struct FuzzyMatch {
    let score: Int
    let hits: [Int]
}

struct GotoItem {
    let plugin: Plugin
    let match: FuzzyMatch
}

/// Loose, Sublime-style matching: every typed letter must appear in order.
func fuzzyMatch(_ name: String, _ query: String) -> FuzzyMatch? {
    let q = Array(query.lowercased().filter { !$0.isWhitespace })
    if q.isEmpty { return FuzzyMatch(score: 0, hits: []) }
    let n = Array(name.lowercased())
    var qi = 0
    var score = 0
    var last = -2
    var hits: [Int] = []
    var i = 0
    while i < n.count && qi < q.count {
        if n[i] == q[qi] {
            hits.append(i)
            score += (i == last + 1 ? 3 : 1) + ((i == 0 || n[i - 1] == " ") ? 2 : 0)
            last = i
            qi += 1
        }
        i += 1
    }
    return qi == q.count ? FuzzyMatch(score: score, hits: hits) : nil
}

enum DateText {
    static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy"
        return f
    }()

    static func format(_ date: Date) -> String {
        Calendar.current.isDateInToday(date) ? "Today" : formatter.string(from: date)
    }
}
