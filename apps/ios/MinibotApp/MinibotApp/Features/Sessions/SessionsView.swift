import MinibotClient
import SwiftUI

struct SessionsView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand

    var body: some View {
        List {
            if let err = app.lastError {
                Section {
                    Text(err)
                        .foregroundStyle(brand.red)
                        .font(.system(size: 13))
                }
                .listRowBackground(brand.lightGreen.opacity(0.001))
            }

            Section {
                ForEach(app.sessions) { session in
                    NavigationLink(value: session) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(session.title.isEmpty ? "未命名会话" : session.title)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(brand.heading)
                            if !session.preview.isEmpty {
                                Text(session.preview)
                                    .font(.system(size: 14))
                                    .foregroundStyle(brand.textSecondary)
                                    .lineLimit(2)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .onDelete(perform: delete)

            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(brand.background)
        .navigationTitle("对话")
        .navigationDestination(for: SessionSummary.self) { session in
            ChatView(session: session)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                connectionBadge
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await create() }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(brand.primary)
                }
                .disabled(app.isBusy)
            }
        }
        .toolbarBackground(brand.background, for: .navigationBar)
        .refreshable {
            await app.ensureReady()
        }
    }

    private var connectionBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)
            Text(statusLabel)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(brand.textSecondary)
        }
    }

    private var statusLabel: String {
        switch app.connectionStatus {
        case .open: return "已连接"
        case .connecting: return "连接中"
        case .reconnecting: return "重连中"
        case .error: return "错误"
        case .closed: return "已断开"
        case .idle: return "空闲"
        }
    }

    private var statusColor: Color {
        switch app.connectionStatus {
        case .open: return brand.green
        case .connecting, .reconnecting: return brand.yellow
        case .error: return brand.red
        default: return brand.gray
        }
    }

    private func create() async {
        do {
            _ = try await app.createSession()
        } catch {
            app.lastError = error.localizedDescription
        }
    }

    private func delete(at offsets: IndexSet) {
        let items = offsets.map { app.sessions[$0] }
        Task {
            for s in items {
                try? await app.deleteSession(s)
            }
        }
    }
}
