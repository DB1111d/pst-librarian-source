import SwiftUI

struct GotoDropdown: View {
    @EnvironmentObject var store: LibraryStore
    let theme: Theme
    private let rowHeight: CGFloat = 36

    var body: some View {
        let matches = store.gotoMatches
        let height = min(CGFloat(max(matches.count, 1)) * rowHeight + 8, 8 * rowHeight + 8)
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    if matches.isEmpty {
                        Text("No match for “\(store.query)” in \(store.focusedList.title)")
                            .font(theme.font(13))
                            .foregroundColor(theme.muted)
                            .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
                            .padding(.horizontal, 14)
                    }
                    ForEach(matches.indices, id: \.self) { index in
                        row(matches[index], index: index).id(index)
                    }
                }
                .padding(.vertical, 4)
            }
            .frame(height: height)
            .onChange(of: store.gotoIndex) { i in proxy.scrollTo(i) }
        }
        .background(RoundedRectangle(cornerRadius: 6).fill(theme.window))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(theme.control))
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
        .frame(maxWidth: 640)
    }

    private func row(_ item: GotoItem, index: Int) -> some View {
        let selected = index == store.gotoIndex
        let n = store.count(item.plugin.id)
        return Button {
            store.open(item.plugin.id)
            store.closeGoto()
        } label: {
            HStack(spacing: 12) {
                Text(highlighted(item)).lineLimit(1)
                Spacer(minLength: 8)
                if let maker = item.plugin.maker {
                    Text(maker).font(theme.font(11)).foregroundColor(theme.muted).lineLimit(1)
                }
                Text("\(n)")
                    .font(theme.font(12))
                    .foregroundColor(n > 0 ? theme.gold : theme.zero)
                    .frame(minWidth: 22, alignment: .trailing)
            }
            .padding(.horizontal, 14)
            .frame(height: rowHeight)
            .background(selected ? theme.selectedRow : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { inside in if inside { store.gotoIndex = index } }
    }

    private func highlighted(_ item: GotoItem) -> AttributedString {
        let hits = Set(item.match.hits)
        var out = AttributedString()
        for (i, ch) in item.plugin.name.enumerated() {
            var part = AttributedString(String(ch))
            let hit = hits.contains(i)
            part.font = theme.font(13, hit ? .bold : .regular)
            part.foregroundColor = hit ? theme.accent : theme.text
            out.append(part)
        }
        return out
    }
}
