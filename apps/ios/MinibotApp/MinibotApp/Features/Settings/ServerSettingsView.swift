import SwiftUI

struct ServerSettingsView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand
    @State private var busy = false
    @State private var alertMessage: String?

    private var zh: Bool { app.preferences.isZh }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SettingsGroup(title: zh ? "Gateway" : "Gateway") {
                    field(zh ? "Base URL" : "Base URL", text: Binding(
                        get: { app.preferences.baseUrl },
                        set: { app.preferences.baseUrl = $0 }
                    ))
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                    divider
                    field(zh ? "Auth Base URL（mini-auth）" : "Auth Base URL (mini-auth)", text: Binding(
                        get: { app.preferences.authBaseUrl },
                        set: { app.preferences.authBaseUrl = $0 }
                    ))
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                    divider
                    secureField(zh ? "Gateway secret（可选）" : "Gateway secret (optional)", text: Binding(
                        get: { app.preferences.gatewaySecret },
                        set: { app.preferences.gatewaySecret = $0 }
                    ))
                    divider
                    secureField(zh ? "Access Token（mini-auth）" : "Access Token (mini-auth)", text: Binding(
                        get: { app.preferences.accessToken },
                        set: { app.preferences.accessToken = $0 }
                    ))
                }

                SettingsGroup(title: zh ? "状态" : "Status") {
                    info(zh ? "连接" : "Connection", connectionLabel)
                    divider
                    info("Bootstrap", app.bootstrapped ? (zh ? "已就绪" : "Ready") : (zh ? "未就绪" : "Not ready"))
                    if let err = app.lastError {
                        divider
                        Text(err)
                            .font(.system(size: 13))
                            .foregroundStyle(brand.red)
                            .padding(14)
                    }
                }

                Button {
                    Task { await reconnect() }
                } label: {
                    Text(busy ? (zh ? "连接中…" : "Connecting…") : (zh ? "保存并重连" : "Save & reconnect"))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(brand.onPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(brand.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(busy)
                .buttonStyle(.plain)

                Text(zh
                     ? "推荐用「账号」页登录 mini-auth。也可粘贴 Access Token / Gateway secret。本地调试：http://127.0.0.1:8766。"
                     : "Prefer mini-auth login under Account. Or paste Access Token / Gateway secret. Local: http://127.0.0.1:8766.")
                    .font(.system(size: 13))
                    .foregroundStyle(brand.textSecondary)
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle(zh ? "服务器" : "Server")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
        .alert(zh ? "提示" : "Notice", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )) {
            Button(zh ? "好" : "OK", role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private var connectionLabel: String {
        switch app.connectionStatus {
        case .open: return zh ? "已连接" : "Connected"
        case .connecting: return zh ? "连接中" : "Connecting"
        case .reconnecting: return zh ? "重连中" : "Reconnecting"
        case .error: return zh ? "错误" : "Error"
        case .closed: return zh ? "已断开" : "Closed"
        case .idle: return zh ? "空闲" : "Idle"
        }
    }

    private var divider: some View {
        Rectangle().fill(brand.border).frame(height: 0.5).padding(.leading, 14)
    }

    private func field(_ label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(brand.textSecondary)
            TextField("", text: text)
                .font(.system(size: 16))
                .foregroundStyle(brand.text)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func secureField(_ label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(brand.textSecondary)
            SecureField("", text: text)
                .font(.system(size: 16))
                .foregroundStyle(brand.text)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func info(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(brand.text)
            Spacer()
            Text(value)
                .font(.system(size: 15))
                .foregroundStyle(brand.textSecondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
    }

    private func reconnect() async {
        busy = true
        defer { busy = false }
        app.rebuildClient()
        await app.ensureReady()
        if let err = app.lastError {
            alertMessage = err
        } else {
            alertMessage = zh ? "已保存并重连" : "Saved and reconnected"
        }
    }
}
