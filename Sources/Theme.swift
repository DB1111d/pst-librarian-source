import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255)
    }
}

enum ThemeKind: String { case light, dark }

struct Theme {
    let kind: ThemeKind
    let window: Color        // main background
    let chrome: Color        // bars and sidebar
    let border: Color
    let control: Color       // control outlines
    let rowLine: Color
    let hover: Color
    let active: Color        // selected sidebar row
    let selectedRow: Color   // ticked preset row
    let text: Color
    let text2: Color
    let muted: Color
    let accent: Color        // links / plugin name
    let highlight: Color     // active tab, selection edge and the sidebar tab in focus
    let onHighlight: Color   // text on top of highlight
    let gold: Color          // counts and dates
    let purple: Color
    let danger: Color
    let pill: Color          // segmented background
    let pillOn: Color        // selected segment
    let folderHeader: Color
    let newRow: Color
    let newBadge: Color
    let zero: Color
    let star: Color
    let folderIcon: Color
    let radius: CGFloat
    let monospaced: Bool

    func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: monospaced ? .monospaced : .default)
    }

    static let light = Theme(
        kind: .light,
        window: Color(hex: 0xfbfbfa), chrome: Color(hex: 0xeef0f2), border: Color(hex: 0xd9dce0),
        control: Color(hex: 0xc9cdd2), rowLine: Color(hex: 0xe4e6e9), hover: Color(hex: 0xf1f3f5),
        active: Color(hex: 0xdde3ea), selectedRow: Color(hex: 0xe6f0fa),
        text: Color(hex: 0x2b2f33), text2: Color(hex: 0x4f555b), muted: Color(hex: 0x6b7178),
        accent: Color(hex: 0x1d6fb8), highlight: Color(hex: 0x3d7a12), onHighlight: Color(hex: 0xffffff), gold: Color(hex: 0x8a6200),
        purple: Color(hex: 0x7a3fc4), danger: Color(hex: 0xc2185b),
        pill: Color(hex: 0xe1e4e8), pillOn: Color(hex: 0xffffff), folderHeader: Color(hex: 0xf3f5f7),
        newRow: Color(hex: 0xeef7e6), newBadge: Color(hex: 0x3d7a12), zero: Color(hex: 0x80868d),
        star: Color(hex: 0xd9a43a), folderIcon: Color(hex: 0xd9a43a),
        radius: 4, monospaced: true)

    static let dark = Theme(
        kind: .dark,
        window: Color(hex: 0x2b2b2b), chrome: Color(hex: 0x212121), border: Color(hex: 0x111111),
        control: Color(hex: 0x4a4a4a), rowLine: Color(hex: 0x363636), hover: Color(hex: 0x333333),
        active: Color(hex: 0x3a4658), selectedRow: Color(hex: 0x2f3c50),
        text: Color(hex: 0xe8e8e8), text2: Color(hex: 0xc4c4c4), muted: Color(hex: 0xa3a3a3),
        accent: Color(hex: 0x6cb2ff), highlight: Color(hex: 0x6cb2ff), onHighlight: Color(hex: 0x10202f), gold: Color(hex: 0xe3c15a),
        purple: Color(hex: 0xc79bff), danger: Color(hex: 0xff7b98),
        pill: Color(hex: 0x161616), pillOn: Color(hex: 0x3c3c3c), folderHeader: Color(hex: 0x303030),
        newRow: Color(hex: 0x26381f), newBadge: Color(hex: 0x3f8f2c), zero: Color(hex: 0x8c8c8c),
        star: Color(hex: 0xe0a93a), folderIcon: Color(hex: 0xd9a43a),
        radius: 6, monospaced: false)
}

struct ThemedButtonStyle: ButtonStyle {
    let theme: Theme
    var color: Color? = nil
    var border: Color? = nil
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(theme.font(12))
            .lineLimit(1)
            .foregroundColor(color ?? theme.text)
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background(RoundedRectangle(cornerRadius: theme.radius)
                .fill(configuration.isPressed ? theme.hover : theme.window))
            .overlay(RoundedRectangle(cornerRadius: theme.radius)
                .stroke(border ?? theme.control, lineWidth: 1))
            .opacity(isEnabled ? 1 : 0.45)
            .contentShape(Rectangle())
    }
}
