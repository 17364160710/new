import SwiftUI

// MARK: - 区块标题

struct SectionHeader: View {
    let title: String
    var icon: String?
    var trailing: String?

    var body: some View {
        HStack(spacing: 7) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 11.5, weight: .semibold))
            }
            Text(title)
                .font(.system(size: 12.5, weight: .semibold))
            Spacer()
            if let trailing = trailing {
                Text(trailing)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.subDim)
            }
        }
        .foregroundStyle(Palette.sub)
    }
}

// MARK: - 指令方块

struct CommandTile: View {
    let cmd: VehicleCommand
    var isRunning: Bool = false
    var compact: Bool = false
    let action: () -> Void

    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: compact ? 7 : 9) {
                ZStack {
                    if isRunning {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(Palette.accent)
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: cmd.icon)
                            .font(.system(size: compact ? 17 : 20, weight: .medium))
                            .foregroundStyle(cmd.isQuery ? Palette.accent2 : Palette.text.opacity(0.92))
                    }
                }
                .frame(height: compact ? 20 : 24)

                Text(cmd.title)
                    .font(.system(size: compact ? 10.5 : 11, weight: .medium))
                    .foregroundStyle(Palette.sub)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, compact ? 11 : 14)
            .background(
                RoundedRectangle(cornerRadius: compact ? 15 : 17, style: .continuous)
                    .fill(Palette.cardHigh)
                    .overlay(
                        RoundedRectangle(cornerRadius: compact ? 15 : 17, style: .continuous)
                            .stroke(Palette.stroke, lineWidth: 1)
                    )
            )
            .scaleEffect(pressed ? 0.94 : 1)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !pressed else { return }
                    withAnimation(.easeOut(duration: 0.12)) { pressed = true }
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.62)) { pressed = false }
                }
        )
    }
}

// MARK: - 主操作按钮

struct PrimaryAction: View {
    let title: String
    let icon: String
    var tint: Color = Palette.accent
    var filled: Bool = true
    var isRunning: Bool = false
    let action: () -> Void

    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                if isRunning {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(filled ? .white : tint)
                        .scaleEffect(0.8)
                        .frame(height: 26)
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(filled ? Color.white : tint)
                        .frame(height: 26)
                }
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(filled ? Color.white.opacity(0.92) : Palette.sub)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        filled
                        ? AnyShapeStyle(LinearGradient(colors: [tint, tint.opacity(0.72)],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(Palette.cardHigh)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(filled ? Color.white.opacity(0.12) : Palette.stroke, lineWidth: 1)
                    )
            )
            .scaleEffect(pressed ? 0.95 : 1)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !pressed else { return }
                    withAnimation(.easeOut(duration: 0.12)) { pressed = true }
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.62)) { pressed = false }
                }
        )
    }
}

// MARK: - 环形进度

struct RingGauge: View {
    var progress: Double
    var lineWidth: CGFloat = 7
    var tint: Color = Palette.accent
    var label: String
    var value: String
    var unit: String

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(
                    AngularGradient(colors: [tint.opacity(0.55), tint], center: .center),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            VStack(spacing: 1) {
                Text(value)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.text)
                Text(unit)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Palette.subDim)
            }

            VStack {
                Spacer()
                Text(label)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(Palette.subDim)
                    .offset(y: 26)
            }
        }
    }
}

// MARK: - Toast

struct ToastView: View {
    let text: String
    let isError: Bool

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isError ? Palette.warn : Palette.ok)
            Text(text)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(Palette.text)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(Capsule().fill(.ultraThinMaterial))
        .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))
        .shadow(color: .black.opacity(0.4), radius: 18, y: 6)
    }
}

// MARK: - 空态

struct EmptyHint: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(Palette.subDim)
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.sub)
            Text(message)
                .font(.system(size: 11.5))
                .foregroundStyle(Palette.subDim)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
    }
}
