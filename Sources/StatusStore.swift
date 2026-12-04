import Foundation
import Combine
import UIKit

/// 车辆快照。只读展示用，不参与任何下发。
struct VehicleSnapshot: Equatable {
    var name: String = "我的奇瑞"
    var vin: String?
    var range: Int?
    var battery: Int?
    var isLocked: Bool?
    var tire: String?
    var charging: Bool?
    var updatedAt: Date?
    var online: Bool = false

    var hasData: Bool {
        range != nil || battery != nil || isLocked != nil || tire != nil
    }
}

protocol StatusProvider: AnyObject {
    func fetch() async throws -> VehicleSnapshot
}

/// 预留：接官方只读接口（车辆状态/位置），需要 accessToken。
final class RESTStatusProvider: StatusProvider {
    func fetch() async throws -> VehicleSnapshot {
        throw NSError(
            domain: "chery.status",
            code: -1,
            userInfo: [NSLocalizedDescriptionKey: "只读通道尚未接入，请先用剪贴板同步"]
        )
    }
}

/// 剪贴板桥接：快捷指令执行「车辆状态」后把结果复制到剪贴板，这里解析。
final class ClipboardStatusProvider: StatusProvider {
    func fetch() async throws -> VehicleSnapshot {
        let text = UIPasteboard.general.string ?? ""
        guard !text.isEmpty else {
            throw NSError(
                domain: "chery.status",
                code: -2,
                userInfo: [NSLocalizedDescriptionKey: "剪贴板为空，请先执行「车辆状态」快捷指令"]
            )
        }
        return Self.parse(text)
    }

    static func parse(_ text: String) -> VehicleSnapshot {
        var snap = VehicleSnapshot()
        snap.updatedAt = Date()

        if let v = firstInt(in: text, patterns: ["续航[^0-9]{0,6}([0-9]{1,4})", "([0-9]{2,4})\\s*km"]) {
            snap.range = v
        }
        if let v = firstInt(in: text, patterns: ["电量[^0-9]{0,6}([0-9]{1,3})", "([0-9]{1,3})\\s*%"]) {
            snap.battery = min(100, v)
        }
        if let v = firstMatch(in: text, patterns: ["胎压[^0-9]{0,6}([0-9\\.\\s/、]{2,20})"]) {
            snap.tire = v.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if text.contains("已锁") || text.contains("闭锁") {
            snap.isLocked = true
        } else if text.contains("未锁") || text.contains("已解锁") || text.contains("解锁") {
            snap.isLocked = false
        }
        if text.contains("充电中") || text.contains("正在充电") {
            snap.charging = true
        }
        if let v = firstMatch(in: text, patterns: ["(L[A-Z0-9]{16})"]) {
            snap.vin = v
        }
        snap.online = snap.hasData
        return snap
    }

    private static func firstInt(in text: String, patterns: [String]) -> Int? {
        for p in patterns {
            if let m = firstMatch(in: text, patterns: [p]), let v = Int(m) {
                return v
            }
        }
        return nil
    }

    private static func firstMatch(in text: String, patterns: [String]) -> String? {
        for p in patterns {
            guard let re = try? NSRegularExpression(pattern: p) else { continue }
            let range = NSRange(text.startIndex..., in: text)
            if let m = re.firstMatch(in: text, range: range), m.numberOfRanges > 1,
               let r = Range(m.range(at: 1), in: text) {
                return String(text[r])
            }
        }
        return nil
    }
}

@MainActor
final class StatusStore: ObservableObject {
    @Published var snapshot = VehicleSnapshot()
    @Published var isLoading = false
    @Published var errorText: String?

    private var provider: StatusProvider = ClipboardStatusProvider()

    func useClipboard() {
        provider = ClipboardStatusProvider()
        Task { await refresh() }
    }

    func useREST() {
        provider = RESTStatusProvider()
        Task { await refresh() }
    }

    var providerName: String {
        provider is ClipboardStatusProvider ? "剪贴板同步" : "只读接口"
    }

    func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        errorText = nil
        do {
            let s = try await provider.fetch()
            snapshot = s
            Haptic.success()
        } catch {
            errorText = error.localizedDescription
            Haptic.error()
        }
        isLoading = false
    }

    func clear() {
        snapshot = VehicleSnapshot()
        errorText = nil
    }

    /// 把真实接口拿到的车辆数据写进快照，供界面统一消费
    func apply(vehicle: Vehicle?, detail: VehicleDetail?) {
        var s = VehicleSnapshot()
        if let v = vehicle {
            s.name = v.name
            s.vin = v.vin
            s.online = true
        }
        if let d = detail {
            s.range = d.range
            s.battery = d.battery
            s.isLocked = d.isLocked
            s.charging = d.isCharging
            s.tire = d.tirePressure
            s.updatedAt = d.updatedAt
        }
        snapshot = s
        errorText = nil
    }
}
