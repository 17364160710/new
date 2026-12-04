import SwiftUI

struct GarageView: View {
    @EnvironmentObject private var vm: ControlViewModel
    @EnvironmentObject private var status: StatusStore
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var vehicles: VehicleService

    private let primaryIDs = ["unlock", "lock", "acOn", "findCar"]

    var body: some View {
        ZStack(alignment: .bottom) {
            AuroraBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    header
                    heroCard
                    quickActions
                    if !vm.recent.isEmpty { recentRow }
                    groupSection(.lock)
                    groupSection(.climate)
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 108)
            }

            if let toast = vm.toast {
                ToastView(text: toast, isError: vm.toastIsError)
                    .padding(.bottom, 14)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.85), value: vm.toast)
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text(status.snapshot.name)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Palette.text)
                Text(subtitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.subDim)
            }
            Spacer()
            Button {
                Task { await reload() }
            } label: {
                ZStack {
                    Circle()
                        .fill(Palette.card)
                        .frame(width: 38, height: 38)
                        .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
                    if status.isLoading || vehicles.isBusy {
                        ProgressView()
                            .tint(Palette.sub)
                            .scaleEffect(0.75)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.sub)
                    }
                }
            }
            .buttonStyle(.plain)
            .disabled(status.isLoading || vehicles.isBusy)
        }
        .padding(.top, 8)
    }

    private func reload() async {
        await auth.refreshIfNeeded()
        do {
            try await vehicles.loadVehicles()
            if let v = vehicles.current {
                try await vehicles.loadDetail(vin: v.vin)
            }
            status.apply(vehicle: vehicles.current, detail: vehicles.detail)
        } catch {
            vehicles.errorText = error.localizedDescription
            Haptic.error()
        }
    }

    private var subtitle: String {
        if let err = vehicles.errorText ?? status.errorText { return err }
        guard let d = status.snapshot.updatedAt else { return "尚未同步车辆数据" }
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return "更新于 \(f.string(from: d)) · \(status.providerName)"
    }

    // MARK: Hero

    private var heroCard: some View {
        GlassCard(padding: 0, radius: 26) {
            VStack(spacing: 0) {
                carStage
                VStack(spacing: 14) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("剩余续航")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Palette.subDim)
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text(status.snapshot.range.map(String.init) ?? "—")
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .foregroundStyle(Palette.text)
                                Text("km")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Palette.subDim)
                            }
                        }
                        Spacer()
                        RingGauge(
                            progress: Double(status.snapshot.battery ?? 0) / 100.0,
                            tint: batteryTint,
                            label: "电量",
                            value: status.snapshot.battery.map(String.init) ?? "—",
                            unit: "%"
                        )
                        .frame(width: 64, height: 64)
                    }

                    Rectangle().fill(Palette.stroke).frame(height: 1)

                    HStack(spacing: 0) {
                        metric("车门", lockText, "lock.fill", lockTint)
                        metric("胎压", status.snapshot.tire ?? "—", "circle.dotted", Palette.subDim)
                        metric("充电", chargeText, "bolt.fill", chargeTint)
                    }
                }
                .padding(18)
            }
        }
    }

    private var carStage: some View {
        ZStack {
            LinearGradient(
                colors: [Palette.accent.opacity(0.16), Palette.accent2.opacity(0.08), .clear],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(height: 132)

            Image(systemName: "car.side.fill")
                .font(.system(size: 84, weight: .regular))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Palette.text.opacity(0.95), Palette.text.opacity(0.38)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: Palette.accent.opacity(0.40), radius: 22, y: 8)
                .offset(y: 4)

            VStack {
                HStack {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(status.snapshot.online ? Palette.ok : Palette.subDim)
                            .frame(width: 6, height: 6)
                        Text(status.snapshot.online ? "在线" : "离线")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.sub)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white.opacity(0.07)))
                    Spacer()
                    if let vin = status.snapshot.vin {
                        Text(String(vin.suffix(6)))
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(Palette.subDim)
                    }
                }
                Spacer()
            }
            .padding(14)
        }
        .frame(height: 132)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var batteryTint: Color {
        guard let b = status.snapshot.battery else { return Palette.subDim }
        if b <= 20 { return Palette.danger }
        if b <= 40 { return Palette.warn }
        return Palette.ok
    }

    private var lockText: String {
        guard let l = status.snapshot.isLocked else { return "—" }
        return l ? "已锁" : "未锁"
    }

    private var lockTint: Color {
        guard let l = status.snapshot.isLocked else { return Palette.subDim }
        return l ? Palette.ok : Palette.warn
    }

    private var chargeText: String {
        guard let c = status.snapshot.charging else { return "—" }
        return c ? "充电中" : "未充电"
    }

    private var chargeTint: Color {
        guard let c = status.snapshot.charging else { return Palette.subDim }
        return c ? Palette.ok : Palette.subDim
    }

    private func metric(_ title: String, _ value: String, _ icon: String, _ tint: Color) -> some View {
        VStack(spacing: 5) {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 10, weight: .semibold))
                Text(title).font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(Palette.subDim)
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Primary actions

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionHeader(title: "快捷控制", icon: "bolt.fill")
            HStack(spacing: 9) {
                ForEach(primaryCommands) { cmd in
                    PrimaryAction(
                        title: cmd.title,
                        icon: cmd.icon,
                        tint: cmd.id == "lock" ? Palette.ok : (cmd.id == "acOn" ? Palette.accent2 : Palette.accent),
                        filled: cmd.id == "unlock",
                        isRunning: vm.running.contains(cmd.id)
                    ) {
                        vm.run(cmd)
                    }
                }
            }
        }
    }

    private var primaryCommands: [VehicleCommand] {
        primaryIDs.compactMap { id in VehicleCommand.all.first { $0.id == id } }
    }

    // MARK: Recent

    private var recentRow: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionHeader(title: "最近使用", icon: "clock.arrow.circlepath")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(vm.recent) { cmd in
                        Button { vm.run(cmd) } label: {
                            HStack(spacing: 6) {
                                Image(systemName: cmd.icon)
                                    .font(.system(size: 11.5, weight: .semibold))
                                Text(cmd.title)
                                    .font(.system(size: 11.5, weight: .medium))
                            }
                            .foregroundStyle(Palette.text.opacity(0.9))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(Palette.cardHigh)
                                    .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 1)
            }
        }
    }

    // MARK: Group

    private func groupSection(_ group: CommandGroup) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionHeader(
                title: group.rawValue,
                icon: group.icon,
                trailing: "\(VehicleCommand.of(group).count) 项"
            )
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: 4),
                spacing: 9
            ) {
                ForEach(VehicleCommand.of(group)) { cmd in
                    CommandTile(
                        cmd: cmd,
                        isRunning: vm.running.contains(cmd.id),
                        compact: true
                    ) {
                        vm.run(cmd)
                    }
                }
            }
        }
    }
}
