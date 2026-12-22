import SwiftUI

// MARK: - Context (token usage)

struct AEContextUsage: Equatable {
    var usedTokens: Int
    var maxTokens: Int
    var inputTokens: Int = 0
    var outputTokens: Int = 0
    var reasoningTokens: Int = 0
    var cachedTokens: Int = 0
    var costUSD: Double? = nil

    var progress: Double {
        guard maxTokens > 0 else { return 0 }
        return min(1, Double(usedTokens) / Double(maxTokens))
    }
}

struct AEContext<Content: View>: View {
    var usage: AEContextUsage
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .environment(\.aeContextUsage, usage)
    }
}

private struct AEContextUsageKey: EnvironmentKey {
    static let defaultValue = AEContextUsage(usedTokens: 0, maxTokens: 1)
}

private extension EnvironmentValues {
    var aeContextUsage: AEContextUsage {
        get { self[AEContextUsageKey.self] }
        set { self[AEContextUsageKey.self] = newValue }
    }
}

struct AEContextTrigger: View {
    @Environment(\.brand) private var brand
    @Environment(\.aeContextUsage) private var usage
    @Binding var isOpen: Bool

    var body: some View {
        Button {
            withAnimation { isOpen.toggle() }
        } label: {
            HStack(spacing: 8) {
                AEContextRing(progress: usage.progress, size: 18)
                Text("\(Int(usage.progress * 100))%")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(brand.textSecondary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(brand.lightGray)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Context usage")
    }
}

struct AEContextContent<Content: View>: View {
    @Environment(\.brand) private var brand
    var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        if isOpen {
            VStack(alignment: .leading, spacing: 8) {
                content()
            }
            .padding(12)
            .background(brand.card)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(brand.border, lineWidth: 0.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}

struct AEContextContentHeader: View {
    @Environment(\.brand) private var brand
    @Environment(\.aeContextUsage) private var usage

    var body: some View {
        HStack {
            AEContextRing(progress: usage.progress, size: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text("Context")
                    .font(.system(size: 14, weight: .semibold))
                Text("\(usage.usedTokens) / \(usage.maxTokens) tokens")
                    .font(.system(size: 12))
                    .foregroundStyle(brand.textSecondary)
            }
            Spacer()
        }
    }
}

struct AEContextContentBody: View {
    @Environment(\.brand) private var brand
    @Environment(\.aeContextUsage) private var usage

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            row("Input", usage.inputTokens)
            row("Output", usage.outputTokens)
            row("Reasoning", usage.reasoningTokens)
            row("Cached", usage.cachedTokens)
        }
    }

    private func row(_ title: String, _ value: Int) -> some View {
        HStack {
            Text(title).foregroundStyle(brand.textSecondary)
            Spacer()
            Text("\(value)").monospacedDigit()
        }
        .font(.system(size: 12))
    }
}

struct AEContextContentFooter: View {
    @Environment(\.brand) private var brand
    @Environment(\.aeContextUsage) private var usage

    var body: some View {
        if let cost = usage.costUSD {
            HStack {
                Text("Est. cost")
                    .foregroundStyle(brand.textSecondary)
                Spacer()
                Text(String(format: "$%.4f", cost))
                    .monospacedDigit()
            }
            .font(.system(size: 12, weight: .medium))
        }
    }
}

struct AEContextRing: View {
    @Environment(\.brand) private var brand
    var progress: Double
    var size: CGFloat = 20

    var body: some View {
        ZStack {
            Circle()
                .stroke(brand.border, lineWidth: max(2, size * 0.12))
            Circle()
                .trim(from: 0, to: progress)
                .stroke(brand.primary, style: StrokeStyle(lineWidth: max(2, size * 0.12), lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Sources

struct AESources<Content: View>: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            content()
        }
        .padding(12)
        .background(brand.card)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(brand.border, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct AESourcesTrigger: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    var count: Int

    var body: some View {
        Button {
            withAnimation { isOpen.toggle() }
        } label: {
            HStack {
                Image(systemName: "link")
                Text("Sources (\(count))")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .rotationEffect(.degrees(isOpen ? 90 : 0))
            }
            .foregroundStyle(brand.text)
        }
        .buttonStyle(.plain)
    }
}

struct AESourcesContent<Content: View>: View {
    var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        if isOpen {
            VStack(alignment: .leading, spacing: 8) { content() }
        }
    }
}

struct AESource: View {
    @Environment(\.brand) private var brand
    var title: String
    var url: URL?

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "globe")
                .font(.system(size: 12))
                .foregroundStyle(brand.muted)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(brand.text)
                if let url {
                    Text(url.host ?? url.absoluteString)
                        .font(.system(size: 11))
                        .foregroundStyle(brand.textSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Inline Citation

struct AEInlineCitation: View {
    var text: String
    var sources: [AECitationSource]

    @State private var showCard = false
    @State private var index = 0

    var body: some View {
        Text(text)
            .underline()
            .onTapGesture { showCard.toggle() }
            .popover(isPresented: $showCard) {
                AEInlineCitationCard(sources: sources, index: $index)
                    .frame(minWidth: 260, idealWidth: 300)
                    .padding(12)
            }
    }
}

struct AECitationSource: Identifiable, Equatable {
    let id: String
    var title: String
    var url: URL?
    var quote: String?
}

struct AEInlineCitationCard: View {
    @Environment(\.brand) private var brand
    var sources: [AECitationSource]
    @Binding var index: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(index + 1)/\(max(sources.count, 1))")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(brand.textSecondary)
                Spacer()
                Button {
                    index = max(0, index - 1)
                } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(index <= 0)
                Button {
                    index = min(sources.count - 1, index + 1)
                } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(index >= sources.count - 1)
            }
            .buttonStyle(.plain)

            if sources.indices.contains(index) {
                let s = sources[index]
                Text(s.title)
                    .font(.system(size: 14, weight: .semibold))
                if let url = s.url {
                    Text(url.absoluteString)
                        .font(.system(size: 11))
                        .foregroundStyle(brand.textSecondary)
                        .lineLimit(2)
                }
                if let quote = s.quote {
                    Text("“\(quote)”")
                        .font(.system(size: 12))
                        .foregroundStyle(brand.textSecondary)
                        .padding(.top, 4)
                }
            }
        }
    }
}

// MARK: - Model Selector

struct AEModelOption: Identifiable, Equatable {
    let id: String
    var name: String
    var provider: String
    var systemImage: String = "cpu"
}

struct AEModelSelector: View {
    @Environment(\.brand) private var brand
    @Binding var selection: String
    var models: [AEModelOption]
    @State private var query = ""
    @State private var isOpen = false

    private var filtered: [AEModelOption] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return models }
        return models.filter {
            $0.name.lowercased().contains(q) || $0.provider.lowercased().contains(q)
        }
    }

    private var selected: AEModelOption? {
        models.first { $0.id == selection }
    }

    var body: some View {
        Menu {
            TextField("Search models", text: $query)
            Divider()
            ForEach(Dictionary(grouping: filtered, by: \.provider).sorted(by: { $0.key < $1.key }), id: \.key) { provider, items in
                Section(provider) {
                    ForEach(items) { model in
                        Button {
                            selection = model.id
                        } label: {
                            Label(model.name, systemImage: model.systemImage)
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: selected?.systemImage ?? "cpu")
                Text(selected?.name ?? "Select model")
                    .font(.system(size: 13, weight: .medium))
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(brand.text)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(brand.lightGray)
            .clipShape(Capsule())
        }
    }
}
