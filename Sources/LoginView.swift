import SwiftUI
import UIKit

struct LoginView: View {
    @EnvironmentObject private var auth: AuthService

    enum Mode: String, CaseIterable {
        case password = "密码登录"
        case code = "验证码登录"
    }

    @State private var mode: Mode = .password
    @State private var phone = ""
    @State private var password = ""
    @State private var code = ""
    @State private var agreed = false
    @State private var errorMsg: String?
    @State private var countdown = 0
    @State private var timer: Timer?
    @FocusState private var focus: Field?

    enum Field { case phone, password, code }

    private var phoneValid: Bool {
        phone.count == 11 && phone.allSatisfy(\.isNumber)
    }

    private var canSubmit: Bool {
        guard phoneValid, agreed else { return false }
        return mode == .password ? password.count >= 6 : code.count >= 4
    }

    var body: some View {
        ZStack {
            AuroraBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    brand
                    titleBlock
                    modeSwitch
                    fields
                    errorBlock
                    submitButton
                    agreement
                    footerHint
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .onDisappear { timer?.invalidate() }
    }

    // MARK: 品牌区

    private var brand: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Palette.accent, Palette.accent.opacity(0.62)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 62, height: 62)
                    .shadow(color: Palette.accent.opacity(0.42), radius: 18, y: 8)

                Image(systemName: "car.fill")
                    .font(.system(size: 27, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .padding(.top, 56)
            .padding(.bottom, 26)
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("登录奇瑞账号")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Palette.text)
            Text("使用与官方 App 相同的账号，登录后即可查看车辆状态")
                .font(.system(size: 12.5))
                .foregroundStyle(Palette.subDim)
                .lineSpacing(3)
        }
        .padding(.bottom, 24)
    }

    // MARK: 模式切换

    private var modeSwitch: some View {
        HStack(spacing: 0) {
            ForEach(Mode.allCases, id: \.self) { m in
                Button {
                    guard mode != m else { return }
                    withAnimation(.easeOut(duration: 0.18)) { mode = m }
                    Haptic.soft()
                } label: {
                    Text(m.rawValue)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(mode == m ? Palette.text : Palette.subDim)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(mode == m ? Palette.cardHigh : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Palette.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Palette.stroke, lineWidth: 1)
                )
        )
        .padding(.bottom, 20)
    }

    // MARK: 输入区

    private var fields: some View {
        VStack(spacing: 12) {
            inputShell(icon: "iphone") {
                TextField("手机号", text: $phone)
                    .keyboardType(.numberPad)
                    .focused($focus, equals: .phone)
                    .font(.system(size: 14.5, design: .monospaced))
                    .foregroundStyle(Palette.text)
                    .accentColor(Palette.accent)
                    .onChange(of: phone) { newValue in
                        let digits = newValue.filter(\.isNumber)
                        if digits.count > 11 { phone = String(digits.prefix(11)) }
                        else if digits != newValue { phone = digits }
                    }
            }

            if mode == .password {
                inputShell(icon: "lock") {
                    SecureField("密码", text: $password)
                        .focused($focus, equals: .password)
                        .font(.system(size: 14.5))
                        .foregroundStyle(Palette.text)
                        .accentColor(Palette.accent)
                }
            } else {
                inputShell(icon: "message") {
                    HStack(spacing: 10) {
                        TextField("验证码", text: $code)
                            .keyboardType(.numberPad)
                            .focused($focus, equals: .code)
                            .font(.system(size: 14.5, design: .monospaced))
                            .foregroundStyle(Palette.text)
                            .accentColor(Palette.accent)

                        Button {
                            sendCode()
                        } label: {
                            Text(countdown > 0 ? "\(countdown)s" : "获取验证码")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(countdown > 0 ? Palette.subDim : Palette.accent2)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule().fill(Color.white.opacity(0.06))
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(countdown > 0 || !phoneValid || auth.isBusy)
                    }
                }
            }
        }
        .padding(.bottom, 14)
    }

    private func inputShell<Content: View>(icon: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Palette.subDim)
                .frame(width: 18)
            content()
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Palette.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(Palette.stroke, lineWidth: 1)
                )
        )
    }

    // MARK: 错误

    @ViewBuilder
    private var errorBlock: some View {
        if let msg = errorMsg ?? auth.errorText {
            HStack(alignment: .top, spacing: 7) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 10.5))
                    .padding(.top, 2)
                Text(msg)
                    .font(.system(size: 11.5))
                    .lineSpacing(2)
            }
            .foregroundStyle(Palette.warn)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 10)
        }
    }

    // MARK: 提交

    private var submitButton: some View {
        Button {
            submit()
        } label: {
            HStack(spacing: 8) {
                if auth.isBusy {
                    ProgressView().tint(.white).scaleEffect(0.8)
                }
                Text(auth.isBusy ? "登录中…" : "登录")
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: canSubmit
                            ? [Palette.accent, Palette.accent.opacity(0.72)]
                            : [Palette.cardHigh, Palette.cardHigh],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .opacity(canSubmit ? 1 : 0.55)
        }
        .buttonStyle(.plain)
        .disabled(!canSubmit || auth.isBusy)
        .padding(.bottom, 16)
    }

    private var agreement: some View {
        Button {
            agreed.toggle()
            Haptic.soft()
        } label: {
            HStack(alignment: .top, spacing: 9) {
                Image(systemName: agreed ? "checkmark.square.fill" : "square")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(agreed ? Palette.accent : Palette.subDim)
                Text("我已阅读并同意《用户协议》与《隐私政策》，账号信息仅保存在本机钥匙串，不会上传到任何第三方。")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.subDim)
                    .lineSpacing(3)
                    .multilineTextAlignment(.leading)
            }
        }
        .buttonStyle(.plain)
        .padding(.bottom, 22)
    }

    private var footerHint: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "info.circle")
                    .font(.system(size: 10))
                Text("登录请求直接发往 uaa2c.chery.cn，与官方 App 同一接口")
                    .font(.system(size: 10.5))
            }
            .foregroundStyle(Palette.subDim.opacity(0.85))

            if !auth.lastDebug.isEmpty {
                Text(auth.lastDebug)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(Palette.subDim.opacity(0.55))
                    .lineLimit(3)
            }
        }
    }

    // MARK: 动作

    private func sendCode() {
        guard phoneValid else { return }
        errorMsg = nil
        Task {
            do {
                try await auth.sendSMSCode(phone: phone)
                countdown = 60
                timer?.invalidate()
                timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                    Task { @MainActor in
                        if countdown > 0 { countdown -= 1 } else { timer?.invalidate() }
                    }
                }
                Haptic.success()
            } catch {
                errorMsg = error.localizedDescription
                Haptic.error()
            }
        }
    }

    private func submit() {
        focus = nil
        errorMsg = nil
        Haptic.tap()
        Task {
            do {
                if mode == .password {
                    try await auth.login(phone: phone, password: password)
                } else {
                    try await auth.loginByCode(phone: phone, code: code)
                }
                Haptic.success()
            } catch {
                errorMsg = error.localizedDescription
                Haptic.error()
            }
        }
    }
}
