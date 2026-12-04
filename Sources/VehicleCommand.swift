import Foundation

enum CommandGroup: String, CaseIterable, Identifiable {
    case lock    = "门锁"
    case window  = "车窗天窗"
    case climate = "空调座椅"
    case info    = "车辆信息"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .lock:    return "lock.shield"
        case .window:  return "rectangle.split.3x1"
        case .climate: return "wind"
        case .info:    return "gauge"
        }
    }
}

/// 一条车控指令。shortcutName 必须与奇瑞 App 内 Siri Intent 的标题完全一致。
struct VehicleCommand: Identifiable, Hashable {
    let id: String
    let title: String
    let shortcutName: String
    let icon: String
    let group: CommandGroup
    var isQuery: Bool = false

    static func == (l: VehicleCommand, r: VehicleCommand) -> Bool { l.id == r.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

extension VehicleCommand {
    /// 从 CHShortCut.intentdefinition 反解出的 27 条后台指令
    static let all: [VehicleCommand] = [
        // 门锁
        .init(id: "unlock",    title: "解锁",      shortcutName: "车门解锁",       icon: "lock.open.fill",  group: .lock),
        .init(id: "lock",      title: "上锁",      shortcutName: "车门闭锁",       icon: "lock.fill",       group: .lock),
        .init(id: "trunk",     title: "后备箱",    shortcutName: "打开后备箱锁",   icon: "car.fill",        group: .lock),
        .init(id: "tailgate",  title: "尾门开",    shortcutName: "电动尾门开启",   icon: "arrow.up.square.fill",   group: .lock),
        .init(id: "tailgateC", title: "尾门关",    shortcutName: "电动尾门关闭",   icon: "arrow.down.square.fill", group: .lock),

        // 车窗天窗
        .init(id: "winOpen",   title: "车窗开",    shortcutName: "车窗开启",       icon: "arrow.up.circle.fill",   group: .window),
        .init(id: "winClose",  title: "车窗关",    shortcutName: "车窗关闭",       icon: "arrow.down.circle.fill", group: .window),
        .init(id: "winVen",    title: "通风",      shortcutName: "车窗通风",       icon: "wind",            group: .window),
        .init(id: "sunAll",    title: "天窗全开",  shortcutName: "天窗全开",       icon: "sun.max.fill",    group: .window),
        .init(id: "sunRaise",  title: "天窗翘起",  shortcutName: "天窗翘起",       icon: "sun.max",         group: .window),
        .init(id: "sunClose",  title: "天窗关",    shortcutName: "天窗关闭",       icon: "sun.min",         group: .window),

        // 空调座椅
        .init(id: "acOn",      title: "空调开",    shortcutName: "打开空调",       icon: "snowflake",       group: .climate),
        .init(id: "acOff",     title: "空调关",    shortcutName: "关闭空调",       icon: "fanblades.slash", group: .climate),
        .init(id: "heatAll",   title: "一键升温",  shortcutName: "打开一键升温",   icon: "flame.fill",      group: .climate),
        .init(id: "heatAllC",  title: "取消升温",  shortcutName: "关闭一键升温",   icon: "flame",           group: .climate),
        .init(id: "wheelOn",   title: "方向盘热",  shortcutName: "方向盘加热打开", icon: "steeringwheel",   group: .climate),
        .init(id: "wheelOff",  title: "关方向盘热", shortcutName: "方向盘加热关闭", icon: "steeringwheel",  group: .climate),
        .init(id: "seatLOn",   title: "主驾加热",  shortcutName: "打开主驾座椅加热", icon: "chair.fill",    group: .climate),
        .init(id: "seatLOff",  title: "关主驾热",  shortcutName: "关闭主驾座椅加热", icon: "chair",         group: .climate),
        .init(id: "seatROn",   title: "副驾加热",  shortcutName: "打开副驾座椅加热", icon: "chair.lounge.fill", group: .climate),
        .init(id: "seatROff",  title: "关副驾热",  shortcutName: "关闭副驾座椅加热", icon: "chair.lounge",  group: .climate),

        // 车辆信息
        .init(id: "qState",    title: "车辆状态",  shortcutName: "车辆状态",       icon: "checkmark.seal.fill", group: .info, isQuery: true),
        .init(id: "qLoc",      title: "车辆位置",  shortcutName: "车辆位置",       icon: "location.fill",   group: .info, isQuery: true),
        .init(id: "qRange",    title: "续航",      shortcutName: "车辆续航",       icon: "bolt.car.fill",   group: .info, isQuery: true),
        .init(id: "qCharge",   title: "充电状态",  shortcutName: "充电状态",       icon: "bolt.fill",       group: .info, isQuery: true),
        .init(id: "qTire",     title: "胎压",      shortcutName: "胎压信息",       icon: "circle.dotted",   group: .info, isQuery: true),
        .init(id: "findCar",   title: "寻车",      shortcutName: "鸣笛闪灯",       icon: "dot.radiowaves.left.and.right", group: .info),
    ]

    static func of(_ group: CommandGroup) -> [VehicleCommand] {
        all.filter { $0.group == group }
    }
}
