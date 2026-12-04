import SwiftUI

struct ControlDeckView: View {
    @EnvironmentObject private var vm: ControlViewModel
    @State private var query = ""

    var body: some View {
        ZStack(alignment: .bottom) {
            AuroraBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    header
                    searchField

                    if filtered.isEmpty {
                        EmptyHint(
                            icon: "magnifyingglass",
                            title: "没有匹配的指令",
                            message: "试试「解锁」「空调」「天窗」"
                        )
                        .padding(.top, 40)
                    } else {
                        ForEach(CommandGroup.allCases) { group in
                            let items = filtered.filter { $0.group == group }
                            if !items.isEmpty {
                                groupSection(group, items: items)
                            }
                        }
                    }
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

    private var filtered: [VehicleCommand] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return VehicleCommand.all }
        return VehicleCommand.all.filter {
            $0.title.localizedCaseInsensitiveContains(q)
            || $0.shortcutName.localizedCaseInsensitiveContains(q)
            || $0.group.rawValue.localizedCaseInsensitiveContains(q)
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text("全部控制")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Palette.text)
                Text("共 \(VehicleCommand.all.count) 条后台指令 · \(vm.executorKind)通道")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.subDim)
            }
            Spacer()
        }
        .padding(.top, 8)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Palette.subDim)
            TextField("搜索指令", text: $query)
                .font(.system(size: 13))
                .foregroundStyle(Palette.text)
                .accentColor(Palette.accent)
                .submitLabel(.search)
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.subDim)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Palette.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Palette.stroke, lineWidth: 1)
                )
        )
    }

    private func groupSection(_ group: CommandGroup, items: [VehicleCommand]) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionHeader(title: group.rawValue, icon: group.icon, trailing: "\(items.count) 项")
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: 3),
                spacing: 9
            ) {
                ForEach(items) { cmd in
                    CommandTile(cmd: cmd, isRunning: vm.running.contains(cmd.id)) {
                        vm.run(cmd)
                    }
                }
            }
        }
    }
}
