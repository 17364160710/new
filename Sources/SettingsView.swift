import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var vm: ControlViewModel
    @EnvironmentObject private var status: StatusStore
    @EnvironmentObject private var auth: AuthService
    @State private var showSecurity = false

    var body: some View {
        ZStack {
            AuroraBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    header
                    accountSection
                    dataSection
                    channelSection
                    safetySection
                    aboutSection
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 108)
            }
        }
    }

    private var accountSection: some View {
        GlassCard(padding: 16) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Palette.accent.opacity(0.16))
                        .frame(width: 42, height: 42)
                    Image(systemName: "person.fill")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Palette.accent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(auth.profile?.nickname ?? "奇瑞账号")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Text(auth.profile?.phone ?? "已登录 · 令牌存于本机钥匙串")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.subDim)
                }

                Spacer()

                Button {
                    Haptic.tap()
                    auth.logout()
                } label: {
                    Text("退出")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Palette.danger)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(Palette.danger.opacity(0.12)))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("设置")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Palette.text)
            Text("执行通道、数据源与安全策略")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Palette.subDim)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    // MARK: 数据源

    private var dataSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionHeader(title: "车辆数据", icon: "antenna.radiowaves.left.and.right")

            GlassCard(padding: 16) {
                VStack(spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("当前数据源")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text(status.providerName)
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.subDim)
                        }
                        Spacer()
                        Text(status.snapshot.hasData ? "有数据" : "空")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(status.snapshot.hasData ? Palette.ok : Palette.subDim)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.white.opacity(0.06)))
                    }

                    rowDivider

                    Button {
                        status.useClipboard()
                        Haptic.tap()
                    } label: {
                        actionRow(
                            icon: "doc.on.clipboard",
                            title: "从剪贴板同步",
                            detail: "先跑「车辆状态」快捷指令"
                        )
                    }
                    .buttonStyle(.plain)

                    rowDivider

                    Button {
                        status.useREST()
                    } label: {
                        actionRow(
                            icon: "network",
                            title: "只读接口",
                            detail: "需接入 accessToken，暂未启用",
                            disabled: true
                        )
                    }
                    .buttonStyle(.plain)

                    if let err = status.errorText {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 10))
                            Text(err)
                                .font(.system(size: 11))
                                .lineLimit(2)
                        }
                        .foregroundStyle(Palette.warn)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
    }

    // MARK: 通道

    private var channelSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionHeader(title: "执行通道", icon: "arrow.triangle.branch")

            GlassCard(padding: 16) {
                VStack(spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("控车方式")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text("调用奇瑞 App 内置后台指令，不打开原 App")
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.subDim)
                        }
                        Spacer()
                        Text(vm.executorKind)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Palette.accent2)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Palette.accent2.opacity(0.14)))
                    }

                    rowDivider

                    Toggle(isOn: Binding(
                        get: { vm.requireConfirm },
                        set: { vm.setRequireConfirm($0) }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("敏感指令二次确认")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text("解锁、尾门、天窗等操作前先确认")
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.subDim)
                        }
                    }
                    .tint(Palette.accent)
                }
            }
        }
    }

    // MARK: 安全

    private var safetySection: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionHeader(title: "安全", icon: "lock.shield")

            GlassCard(padding: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    Button {
                        withAnimation { showSecurity.toggle() }
                    } label: {
                        HStack {
                            Text("安全须知")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Image(systemName: showSecurity ? "chevron.up" : "chevron.down")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.subDim)
                        }
                    }
                    .buttonStyle(.plain)

                    if showSecurity {
                        VStack(alignment: .leading, spacing: 8) {
                            tip("本 App 不保存账号密码，也不与任何第三方服务器通信")
                            tip("控车动作由系统「快捷指令」调用奇瑞官方 App 执行，权限体系不变")
                            tip("每次下发均为一次性触发，不存在后台长期驻留")
                            tip("车控属安全敏感操作，请勿在驾驶过程中使用")
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }
        }
    }

    // MARK: 关于

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionHeader(title: "关于", icon: "info.circle")

            GlassCard(padding: 16) {
                VStack(spacing: 12) {
                    infoRow("版本", "1.0.0 (1)")
                    rowDivider
                    infoRow("最低系统", "iOS 16.0")
                    rowDivider
                    infoRow("指令总数", "\(VehicleCommand.all.count)")
                    rowDivider
                    infoRow("数据来源", "快捷指令 / 官方 App")
                }
            }
        }
    }

    // MARK: 原子组件

    private var rowDivider: some View {
        Rectangle()
            .fill(Palette.stroke)
            .frame(height: 1)
    }

    private func actionRow(icon: String, title: String, detail: String, disabled: Bool = false) -> some View {
        HStack(spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(disabled ? Palette.subDim : Palette.accent2)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(disabled ? Palette.subDim : Palette.text)
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.subDim)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Palette.subDim.opacity(0.6))
        }
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12.5))
                .foregroundStyle(Palette.sub)
            Spacer()
            Text(value)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(Palette.text.opacity(0.88))
        }
    }

    private func tip(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Circle()
                .fill(Palette.accent.opacity(0.8))
                .frame(width: 4, height: 4)
                .padding(.top, 6)
            Text(text)
                .font(.system(size: 11.5))
                .foregroundStyle(Palette.sub)
                .lineSpacing(3)
        }
    }
}
