import SwiftUI

/// Mini brand palette — mirrors `minibot-react-native` `lib/theme/presets/brand.ts`.
struct BrandPalette {
    let text: Color
    let heading: Color
    let textSecondary: Color
    let background: Color
    let card: Color
    let border: Color
    let icon: Color
    let tabIconDefault: Color
    let tabIconSelected: Color
    let userBubble: Color
    let userBubbleText: Color
    let assistantBubble: Color
    let composerBorder: Color
    let primary: Color
    let onPrimary: Color
    let muted: Color
    let gray: Color
    let lightGray: Color
    let green: Color
    let lightGreen: Color
    let red: Color
    let yellow: Color

    static let light = BrandPalette(
        text: Color(hex: 0x080808),
        heading: Color(hex: 0x080808),
        textSecondary: Color(hex: 0x666666),
        background: Color(hex: 0xFFFFFF),
        card: Color(hex: 0xFFFFFF),
        border: Color(hex: 0xDEDEDE),
        icon: Color(hex: 0x8A8A8A),
        tabIconDefault: Color(hex: 0x8A8A8A),
        tabIconSelected: Color(hex: 0x080808),
        userBubble: Color(hex: 0xF5F5F5),
        userBubbleText: Color(hex: 0x080808),
        assistantBubble: .clear,
        composerBorder: Color(hex: 0xDEDEDE),
        primary: Color(hex: 0x080808),
        onPrimary: Color(hex: 0xFFFFFF),
        muted: Color(hex: 0x666666),
        gray: Color(hex: 0x8A8A8A),
        lightGray: Color(hex: 0xEEEEEE),
        green: Color(hex: 0x027A48),
        lightGreen: Color(hex: 0xECFDF3),
        red: Color(hex: 0xB42318),
        yellow: Color(hex: 0xB54708)
    )

    static let dark = BrandPalette(
        text: Color(hex: 0xF5F5F5),
        heading: Color(hex: 0xF5F5F5),
        textSecondary: Color(hex: 0xA3A3A3),
        background: Color(hex: 0x080808),
        card: Color(hex: 0x141414),
        border: Color(hex: 0x2A2A2A),
        icon: Color(hex: 0x8A8A8A),
        tabIconDefault: Color(hex: 0x8A8A8A),
        tabIconSelected: Color(hex: 0xF5F5F5),
        userBubble: Color(hex: 0x141414),
        userBubbleText: Color(hex: 0xF5F5F5),
        assistantBubble: .clear,
        composerBorder: Color(hex: 0x2A2A2A),
        primary: Color(hex: 0xF5F5F5),
        onPrimary: Color(hex: 0x080808),
        muted: Color(hex: 0xA3A3A3),
        gray: Color(hex: 0x8A8A8A),
        lightGray: Color(hex: 0x1F1F1F),
        green: Color(hex: 0x32D583),
        lightGreen: Color(hex: 0x0F2A1C),
        red: Color(hex: 0xF97066),
        yellow: Color(hex: 0xFDB022)
    )

    static func current(_ scheme: ColorScheme) -> BrandPalette {
        scheme == .dark ? .dark : .light
    }
}

enum AppTheme {
    static func palette(_ scheme: ColorScheme, pack: ThemePack = .brand) -> BrandPalette {
        pack.palette(scheme: scheme)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}

private struct BrandPaletteKey: EnvironmentKey {
    static let defaultValue = BrandPalette.light
}

extension EnvironmentValues {
    var brand: BrandPalette {
        get { self[BrandPaletteKey.self] }
        set { self[BrandPaletteKey.self] = newValue }
    }
}

extension View {
    func brandPalette(_ scheme: ColorScheme, pack: ThemePack = .brand) -> some View {
        let palette = pack.palette(scheme: scheme)
        return environment(\.brand, palette).tint(palette.primary)
    }
}
