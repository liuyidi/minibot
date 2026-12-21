import SwiftUI

/// Light-only auth surface — mirrors RN `MiniLoginScreen` (email OTP + demo).
struct LoginView: View {
    @EnvironmentObject private var app: AppModel

    @State private var mode: Mode = .login
    @State private var email = ""
    @State private var username = ""
    @State private var code = ""
    @State private var sentEmail: String?
    @State private var debugCode: String?
    @State private var cooldown = 0
    @State private var errorText = ""
    @State private var loadingSend = false
    @State private var loadingVerify = false
    @State private var loadingDemo = false

    private enum Mode { case login, register }

    private var zh: Bool { app.preferences.isZh }
    private var isBusy: Bool { loadingSend || loadingVerify || loadingDemo }
    private var isRegister: Bool { mode == .register }
    private var canResend: Bool { cooldown == 0 && !loadingSend }

    private var actionLabel: String {
        if loadingVerify { return zh ? "登录中..." : "Continuing..." }
        if loadingSend { return zh ? "发送中..." : "Sending..." }
        return zh ? "继续" : "Continue"
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.white.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Minibot")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x666666))
                        .padding(.bottom, 8)

                    Text(isRegister
                         ? (zh ? "创建你的 Minibot 账号" : "Create your Minibot account")
                         : (zh ? "欢迎回来" : "Welcome back"))
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(Color(hex: 0x080808))
                        .padding(.bottom, 28)

                    providerStub(title: zh ? "使用 Google 继续" : "Continue with Google", systemImage: "g.circle")
                        .padding(.bottom, 10)
                    providerStub(title: zh ? "使用 GitHub 继续" : "Continue with GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                        .padding(.bottom, 20)

                    Text(zh ? "或" : "or")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color(hex: 0x8A8A8A))
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 16)

                    if !errorText.isEmpty {
                        Text(errorText)
                            .font(.system(size: 14))
                            .foregroundStyle(Color(hex: 0xB42318))
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(hex: 0xFFF1F0))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .padding(.bottom, 14)
                    }

                    if isRegister {
                        field(
                            label: zh ? "用户名" : "Username",
                            placeholder: zh ? "请输入用户名" : "Enter a username",
                            text: $username
                        )
                        .padding(.bottom, 12)
                    }

                    field(
                        label: zh ? "邮箱" : "Email",
                        placeholder: zh ? "请输入邮箱" : "Enter your email",
                        text: $email,
                        keyboard: .emailAddress
                    )
                    .padding(.bottom, 12)

                    if sentEmail != nil {
                        field(
                            label: zh ? "验证码" : "Code",
                            placeholder: zh ? "输入验证码" : "Enter code",
                            text: $code,
                            keyboard: .numberPad,
                            hint: zh ? "验证码已发送至 \(sentEmail ?? "")" : "Code sent to \(sentEmail ?? "")"
                        )
                        .padding(.bottom, 12)
                        .textContentType(.oneTimeCode)

                        if let debugCode, !debugCode.isEmpty {
                            Text(zh ? "调试验证码：\(debugCode)" : "Debug code: \(debugCode)")
                                .font(.system(size: 12))
                                .foregroundStyle(Color(hex: 0x8A8A8A))
                                .padding(.bottom, 8)
                        }
                    }

                    Button {
                        Task { await submit() }
                    } label: {
                        HStack {
                            if isBusy { ProgressView().tint(.white) }
                            Text(actionLabel)
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(hex: 0x080808))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .disabled(isBusy)
                    .buttonStyle(.plain)
                    .padding(.top, 4)

                    supportRow
                        .padding(.top, 20)

                    Spacer(minLength: 40)

                    footer
                }
                .padding(.horizontal, 24)
                .padding(.top, 72)
                .padding(.bottom, 24)
            }

            languageToggle
                .padding(.top, 16)
                .padding(.trailing, 20)
        }
        .preferredColorScheme(.light)
        .task(id: cooldown) {
            guard cooldown > 0 else { return }
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            if cooldown > 0 { cooldown -= 1 }
        }
    }

    private var supportRow: some View {
        Group {
            if sentEmail != nil {
                HStack(spacing: 4) {
                    Text(zh ? "没收到验证码？" : "Didn't receive a code?")
                        .foregroundStyle(Color(hex: 0x666666))
                    Button {
                        if canResend { Task { await startEmail() } }
                    } label: {
                        Text(cooldown > 0
                             ? (zh ? "重新发送 (\(cooldown)s)" : "Resend (\(cooldown)s)")
                             : (zh ? "重新发送" : "Resend"))
                            .fontWeight(.semibold)
                            .foregroundStyle(canResend ? Color(hex: 0x080808) : Color(hex: 0xA8A8A8))
                    }
                    .disabled(!canResend)
                    .buttonStyle(.plain)
                }
                .font(.system(size: 14))
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 4) {
                        Text(isRegister
                             ? (zh ? "已有账号？" : "Already have an account?")
                             : (zh ? "还没有账号？" : "No account yet?"))
                            .foregroundStyle(Color(hex: 0x666666))
                        Button {
                            mode = isRegister ? .login : .register
                            errorText = ""
                            sentEmail = nil
                            code = ""
                            debugCode = nil
                        } label: {
                            Text(isRegister ? (zh ? "登录" : "Sign in") : (zh ? "创建账号" : "Create one"))
                                .fontWeight(.semibold)
                                .foregroundStyle(Color(hex: 0x080808))
                        }
                        .buttonStyle(.plain)
                    }
                    .font(.system(size: 14))

                    if !isRegister {
                        Button {
                            Task { await runDemo() }
                        } label: {
                            Text(zh ? "Demo 账号登录" : "Demo account login")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color(hex: 0x080808))
                        }
                        .disabled(isBusy)
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Powered by mini-auth")
                .font(.system(size: 12))
                .foregroundStyle(Color(hex: 0x8A8A8A))
            HStack(spacing: 12) {
                Link(zh ? "隐私政策" : "Privacy", destination: URL(string: "https://auth.liuyidi.me/privacy")!)
                Link(zh ? "服务条款" : "Terms", destination: URL(string: "https://auth.liuyidi.me/terms")!)
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Color(hex: 0x666666))
        }
        .padding(.top, 24)
    }

    private var languageToggle: some View {
        HStack(spacing: 6) {
            Button("中") { app.preferences.language = "zh" }
                .fontWeight(zh ? .bold : .regular)
                .foregroundStyle(zh ? Color(hex: 0x080808) : Color(hex: 0x8A8A8A))
            Text("/").foregroundStyle(Color(hex: 0xA8A8A8))
            Button("EN") { app.preferences.language = "en" }
                .fontWeight(zh ? .regular : .bold)
                .foregroundStyle(zh ? Color(hex: 0x8A8A8A) : Color(hex: 0x080808))
        }
        .font(.system(size: 14))
        .buttonStyle(.plain)
    }

    private func providerStub(title: String, systemImage: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 18))
            Text(title)
                .font(.system(size: 15, weight: .semibold))
            Spacer()
            Text(zh ? "暂未接入" : "Soon")
                .font(.system(size: 12))
                .foregroundStyle(Color(hex: 0x8A8A8A))
        }
        .foregroundStyle(Color(hex: 0x333333))
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(Color(hex: 0xF5F5F5))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color(hex: 0xDEDEDE), lineWidth: 0.5)
        )
        .opacity(0.85)
    }

    private func field(
        label: String,
        placeholder: String,
        text: Binding<String>,
        keyboard: UIKeyboardType = .default,
        hint: String? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color(hex: 0x666666))
            if let hint {
                Text(hint)
                    .font(.system(size: 12))
                    .foregroundStyle(Color(hex: 0x8A8A8A))
            }
            TextField(placeholder, text: text)
                .font(.system(size: 16))
                .foregroundStyle(Color(hex: 0x080808))
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .disabled(isBusy)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color(hex: 0xF5F5F5))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color(hex: 0xA8A8A8).opacity(0.45), lineWidth: 0.5)
                )
        }
    }

    // MARK: - Actions

    private func startEmail() async {
        if isRegister, username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorText = zh ? "请输入用户名。" : "Username is required."
            return
        }
        let normalized = normalizeEmail(email)
        guard !normalized.isEmpty else {
            errorText = zh ? "请输入邮箱。" : "Email is required."
            return
        }
        errorText = ""
        loadingSend = true
        defer { loadingSend = false }
        do {
            let result = try await MiniAuthClient.startEmailLogin(
                baseUrl: app.preferences.authBaseUrl,
                email: normalized
            )
            sentEmail = result.email.isEmpty ? normalized : result.email
            debugCode = result.debugCode
            cooldown = max(result.resendAfterSeconds, 1)
            if let debug = result.debugCode, !debug.isEmpty {
                code = debug
            }
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func submit() async {
        if code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            await startEmail()
            return
        }
        if isRegister, username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorText = zh ? "请输入用户名。" : "Username is required."
            return
        }
        let normalized = normalizeEmail(email)
        guard !normalized.isEmpty else {
            errorText = zh ? "请输入邮箱。" : "Email is required."
            return
        }
        errorText = ""
        loadingVerify = true
        defer { loadingVerify = false }
        do {
            let response = try await MiniAuthClient.verifyEmailLogin(
                baseUrl: app.preferences.authBaseUrl,
                email: normalized,
                code: code,
                username: isRegister ? username : nil
            )
            await app.applyAuthResponse(response)
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func runDemo() async {
        errorText = ""
        loadingDemo = true
        defer { loadingDemo = false }
        do {
            let response = try await MiniAuthClient.demoLogin(baseUrl: app.preferences.authBaseUrl)
            await app.applyAuthResponse(response, asGuest: true)
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func normalizeEmail(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
