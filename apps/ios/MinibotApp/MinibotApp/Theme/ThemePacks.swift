import SwiftUI

enum ThemePack: String, CaseIterable, Identifiable {
    case brand
    case claude
    case codex

    var id: String { rawValue }

    var displayNameZh: String {
        switch self {
        case .brand: return "Mini"
        case .claude: return "Claude"
        case .codex: return "Codex"
        }
    }

    var displayNameEn: String { displayNameZh }

    var descriptionZh: String {
        switch self {
        case .brand: return "白底 / 近黑字，黑主按钮"
        case .claude: return "暖奶油 / 橄榄石墨，陶土强调"
        case .codex: return "冷白 / 石墨，墨色强调"
        }
    }

    var swatches: [Color] {
        switch self {
        case .brand:
            return [Color(hex: 0x080808), Color(hex: 0xFFFFFF), Color(hex: 0xF5F5F5)]
        case .claude:
            return [Color(hex: 0xC96442), Color(hex: 0xFAF9F5), Color(hex: 0x141413)]
        case .codex:
            return [Color(hex: 0x1A1C1F), Color(hex: 0xFFFFFF), Color(hex: 0xF4F4F4)]
        }
    }

    func palette(scheme: ColorScheme) -> BrandPalette {
        switch self {
        case .brand:
            return scheme == .dark ? .dark : .light
        case .claude:
            return scheme == .dark ? .claudeDark : .claudeLight
        case .codex:
            return scheme == .dark ? .codexDark : .codexLight
        }
    }
}

extension BrandPalette {
    static let claudeLight = BrandPalette(
        text: Color(hex: 0x141413),
        heading: Color(hex: 0x141413),
        textSecondary: Color(hex: 0x3D3D3A).opacity(0.9),
        background: Color(hex: 0xFAF9F5),
        card: Color(hex: 0xFFFFFF),
        border: Color(hex: 0x1F1E1D).opacity(0.15),
        icon: Color(hex: 0x73726C),
        tabIconDefault: Color(hex: 0x73726C).opacity(0.85),
        tabIconSelected: Color(hex: 0xC96442),
        userBubble: Color(hex: 0xE8E6DC),
        userBubbleText: Color(hex: 0x141413),
        assistantBubble: .clear,
        composerBorder: Color(hex: 0x1F1E1D).opacity(0.3),
        primary: Color(hex: 0xC96442),
        onPrimary: Color(hex: 0xFFFFFF),
        muted: Color(hex: 0x73726C),
        gray: Color(hex: 0x3D3D3A).opacity(0.7),
        lightGray: Color(hex: 0x1F1E1D).opacity(0.08),
        green: Color(hex: 0x265B19),
        lightGreen: Color(hex: 0xE9F1DC),
        red: Color(hex: 0x7F2C28),
        yellow: Color(hex: 0x5A4815)
    )

    static let claudeDark = BrandPalette(
        text: Color(hex: 0xFAF9F5),
        heading: Color(hex: 0xFAF9F5),
        textSecondary: Color(hex: 0xC2C0B6),
        background: Color(hex: 0x141413),
        card: Color(hex: 0x1F1E1D),
        border: Color(hex: 0xFAF9F5).opacity(0.12),
        icon: Color(hex: 0xA3A29A),
        tabIconDefault: Color(hex: 0xA3A29A),
        tabIconSelected: Color(hex: 0xC96442),
        userBubble: Color(hex: 0x2A2926),
        userBubbleText: Color(hex: 0xFAF9F5),
        assistantBubble: .clear,
        composerBorder: Color(hex: 0xFAF9F5).opacity(0.18),
        primary: Color(hex: 0xC96442),
        onPrimary: Color(hex: 0xFFFFFF),
        muted: Color(hex: 0xA3A29A),
        gray: Color(hex: 0xA3A29A),
        lightGray: Color(hex: 0x2A2926),
        green: Color(hex: 0x9BCF87),
        lightGreen: Color(hex: 0x1C2A18),
        red: Color(hex: 0xE07A74),
        yellow: Color(hex: 0xE0C06A)
    )

    static let codexLight = BrandPalette(
        text: Color(hex: 0x1A1C1F),
        heading: Color(hex: 0x1A1C1F),
        textSecondary: Color(hex: 0x1A1C1F).opacity(0.7),
        background: Color(hex: 0xFFFFFF),
        card: Color(hex: 0xF6F6F6),
        border: Color(hex: 0x1A1C1F).opacity(0.08),
        icon: Color(hex: 0x1A1C1F).opacity(0.55),
        tabIconDefault: Color(hex: 0x1A1C1F).opacity(0.45),
        tabIconSelected: Color(hex: 0x1A1C1F),
        userBubble: Color(hex: 0xF4F4F4),
        userBubbleText: Color(hex: 0x1A1C1F),
        assistantBubble: .clear,
        composerBorder: Color(hex: 0x1A1C1F).opacity(0.12),
        primary: Color(hex: 0x1A1C1F),
        onPrimary: Color(hex: 0xFFFFFF),
        muted: Color(hex: 0x6B7280),
        gray: Color(hex: 0x1A1C1F).opacity(0.55),
        lightGray: Color(hex: 0x1A1C1F).opacity(0.08),
        green: Color(hex: 0x40C977),
        lightGreen: Color(hex: 0xDBFFCB),
        red: Color(hex: 0xFA423E),
        yellow: Color(hex: 0xD29922)
    )

    static let codexDark = BrandPalette(
        text: Color(hex: 0xFFFFFF),
        heading: Color(hex: 0xFFFFFF),
        textSecondary: Color(hex: 0xFFFFFF).opacity(0.7),
        background: Color(hex: 0x0D0E10),
        card: Color(hex: 0x1A1C1F),
        border: Color(hex: 0xFFFFFF).opacity(0.1),
        icon: Color(hex: 0xFFFFFF).opacity(0.55),
        tabIconDefault: Color(hex: 0xFFFFFF).opacity(0.45),
        tabIconSelected: Color(hex: 0xFFFFFF),
        userBubble: Color(hex: 0x2A2C30),
        userBubbleText: Color(hex: 0xFFFFFF),
        assistantBubble: .clear,
        composerBorder: Color(hex: 0xFFFFFF).opacity(0.14),
        primary: Color(hex: 0xFFFFFF),
        onPrimary: Color(hex: 0x0D0E10),
        muted: Color(hex: 0x9CA3AF),
        gray: Color(hex: 0xFFFFFF).opacity(0.55),
        lightGray: Color(hex: 0x2A2C30),
        green: Color(hex: 0x40C977),
        lightGreen: Color(hex: 0x14301F),
        red: Color(hex: 0xFA423E),
        yellow: Color(hex: 0xD29922)
    )
}
