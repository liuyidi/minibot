import SwiftUI

enum MainTab: Hashable {
    case chat
    case devices
    case me

    var title: String {
        switch self {
        case .chat: return "对话"
        case .devices: return "设备"
        case .me: return "我的"
        }
    }

    var symbol: String {
        switch self {
        case .chat: return "bubble.left"
        case .devices: return "cpu"
        case .me: return "person"
        }
    }
}

/// Matches RN tabs: card background, hairline border, gray idle / near-black active.
struct MainTabBar: View {
    @Binding var selection: MainTab
    @Environment(\.brand) private var brand

    private let tabs: [MainTab] = [.chat, .devices, .me]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs, id: \.self) { tab in
                tabButton(tab)
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        .background {
            brand.card
                .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(brand.border)
                .frame(height: 0.5)
        }
    }

    private func tabButton(_ tab: MainTab) -> some View {
        let selected = selection == tab
        return Button {
            selection = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.symbol)
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(selected ? brand.tabIconSelected : brand.tabIconDefault)
                    .frame(height: 26)

                Text(tab.title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(selected ? brand.tabIconSelected : brand.tabIconDefault)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
