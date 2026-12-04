import SwiftUI
import UIKit

struct OnboardingView: View {
    @EnvironmentObject private var vm: ControlViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AuroraBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 11) {
                        ZStack {
                            Circle()
                                .fill(Palette.accent.opacity(0.18))
                                .frame(width: 44, height: 44)
                            Image(systemName: "bolt.car.fill")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(Palette.accent)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text("开始之前")
                                .font(.system(size: 19, weight: .bold))
                                .foregroundStyle(Palette.text)
                            Text("只需配置一次")
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.subDim)
                        }
                    }
                    .padding(.top, 22)

                    Text("本 App 不登录、不保存账号，控车动作由系统「快捷指令」调用奇瑞汽车内置的后台指令完成，所以需要你先在快捷指令里建好对应动作。")
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.sub)
                        .lineSpacing(4)

                    VStack(alignment: .leading, spacing: 14) {
                        step("1", "打开系统「快捷指令」App")
                        step("2", "新建指令 → 搜索「奇瑞汽车」")
                        step("3", "选择动作（如「车门解锁」）并保存")
                        step("4", "回到这里点对应按钮即可")
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Palette.card)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(Palette.stroke, lineWidth: 1)
                            )
                    )

                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.accent2)
                            .padding(.top, 1)
                        Text("指令名称必须与按钮一致，例如按钮「解锁」对应快捷指令名「车门解锁」。建议先只建常用的 6 个：车门解锁、车门闭锁、打开空调、鸣笛闪灯、电动尾门开启、车窗关闭。")
                            .font(.system(size: 11.5))
                            .foregroundStyle(Palette.subDim)
                            .lineSpacing(3)
                    }

                    Button {
                        if let url = URL(string: "shortcuts://") {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "arrow.up.forward.app.fill")
                                .font(.system(size: 13, weight: .semibold))
                            Text("打开快捷指令")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Palette.accent, Palette.accent.opacity(0.74)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        vm.finishOnboarding()
                        dismiss()
                    } label: {
                        Text("知道了")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(Palette.sub)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 28)
            }
        }
    }

    private func step(_ n: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 11) {
            Text(n)
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 19, height: 19)
                .background(Circle().fill(Palette.accent.opacity(0.95)))
            Text(text)
                .font(.system(size: 12.5))
                .foregroundStyle(Palette.text.opacity(0.85))
                .lineSpacing(3)
                .padding(.top, 0.5)
        }
    }
}
