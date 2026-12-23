import SwiftUI

struct SidebarView: View {
    @EnvironmentObject var store: LibraryStore
    let theme: Theme
    private let rowHeight: CGFloat = 30

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            tabRow([.starred, .recent], selected: store.quickTab, collapsed: $store.quickCollapsed)
            if !store.quickCollapsed {
                list(store.quickTab == 0 ? store.starredItems : store.recentItems,
                     maxRows: 7,
                     emptyText: store.quickTab == 0 ? "Right-click a plugin, or use ☆ next to its name, to star it" : "Nothing saved yet")
            }
            Rectangle().fill(theme.border).frame(height: 1)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
            tabRow([.native, .thirdParty], selected: store.libTab, collapsed: $store.libCollapsed)
            if !store.libCollapsed {
                list(store.libTab == 0 ? store.nativeItems : store.thirdPartyItems,
                     maxRows: nil,
                     emptyText: store.libTab == 0 ? "No plugins found" : "No third-party plugins found")
            } else {
                Spacer(minLength: 0)
            }
        }
        .padding(.top, 12)
        .background(theme.chrome)
    }

    private func tabRow(_ lists: [PluginList], selected: Int, collapsed: Binding<Bool>) -> some View {
        HStack(spacing: 6) {
            HStack(spacing: 2) {
                ForEach(lists) { item in
                    let on = lists[selected] == item
                    let focused = store.focusedList == item
                    Button { store.focus(on: item) } label: {
                        Text(item == .starred ? "★ Starred" : item.title)
                            .font(theme.font(12, focused ? .semibold : .regular))
                            .foregroundColor(focused ? theme.onHighlight : (on ? theme.text : theme.text2))
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, minHeight: 28)
                            .background(RoundedRectangle(cornerRadius: 4)
                                .fill(focused ? theme.highlight : (on ? theme.pillOn : Color.clear))
                                .shadow(color: .black.opacity(on ? 0.12 : 0), radius: 1, y: 1))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(RoundedRectangle(cornerRadius: 6).fill(theme.pill))

            Button { collapsed.wrappedValue.toggle() } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .rotationEffect(.degrees(collapsed.wrappedValue ? -90 : 0))
                    .foregroundColor(theme.text2)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 6).fill(theme.window))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(theme.control))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(collapsed.wrappedValue ? "Expand" : "Collapse")
        }
        .padding(.leading, 14)
        .padding(.trailing, 10)
        .padding(.bottom, 8)
    }

    /// maxRows nil = fill all remaining height (the scroll bar adapts to the window size)
    private func list(_ items: [SidebarItem], maxRows: Int?, emptyText: String) -> some View {
        let contentHeight = CGFloat(max(items.count, 1)) * rowHeight
        let maxHeight: CGFloat = maxRows.map { min(contentHeight, CGFloat($0) * rowHeight) } ?? .infinity
        let minHeight: CGFloat = min(contentHeight, rowHeight * 3)
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    if items.isEmpty {
                        Text(emptyText)
                            .font(theme.font(12))
                            .foregroundColor(theme.muted)
                            .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
                            .padding(.leading, 22)
                    }
                    ForEach(items) { item in
                        row(item).id(item.id)
                    }
                }
            }
            .frame(minHeight: minHeight, maxHeight: maxHeight, alignment: .top)
            .onAppear {
                if let active = store.activeTab { proxy.scrollTo(active, anchor: .center) }
            }
            .onChange(of: store.activeTab) { active in
                if let active = active { proxy.scrollTo(active, anchor: .center) }
            }
            .onChange(of: store.libTab) { _ in
                if let active = store.activeTab {
                    DispatchQueue.main.async { proxy.scrollTo(active, anchor: .center) }
                }
            }
        }
    }

    private func row(_ item: SidebarItem) -> some View {
        let on = item.id == store.activeTab
        return Button { store.open(item.id) } label: {
            HStack(spacing: 10) {
                Text(item.name)
                    .font(theme.font(13))
                    .foregroundColor(theme.text)
                    .lineLimit(1)
                    .truncationMode(.tail)
                if store.isStarred(item.id) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9))
                        .foregroundColor(theme.star)
                }
                Spacer(minLength: 4)
                Text("\(item.count)")
                    .font(theme.font(12))
                    .foregroundColor(item.count > 0 ? theme.gold : theme.zero)
            }
            .padding(.leading, 19)
            .padding(.trailing, 18)
            .frame(height: rowHeight)
            .background(on ? theme.active : Color.clear)
            .overlay(alignment: .leading) {
                Rectangle().fill(on ? theme.highlight : Color.clear).frame(width: 3)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(item.tip)
        .contextMenu {
            Button(store.isStarred(item.id) ? "Unstar Plugin" : "Star Plugin") { store.toggleStar(plugin: item.id) }
            Button("Reveal in Finder") { store.revealFolder(plugin: item.id, folder: "") }
        }
    }
}
