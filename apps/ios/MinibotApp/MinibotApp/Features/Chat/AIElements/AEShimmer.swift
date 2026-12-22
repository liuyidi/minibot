import SwiftUI

/// AI Elements `Shimmer` — animated highlight over loading text.
struct AEShimmer: View {
    var text: String
    var duration: Double = 1.6

    @State private var phase: CGFloat = -1

    var body: some View {
        Text(text)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(.clear)
            .overlay {
                LinearGradient(
                    colors: [
                        Color.primary.opacity(0.25),
                        Color.primary.opacity(0.75),
                        Color.primary.opacity(0.25),
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .offset(x: phase * 120)
                .mask(
                    Text(text)
                        .font(.system(size: 15, weight: .medium))
                )
            }
            .onAppear {
                withAnimation(.linear(duration: duration).repeatForever(autoreverses: false)) {
                    phase = 1.2
                }
            }
            .accessibilityLabel(text)
    }
}
