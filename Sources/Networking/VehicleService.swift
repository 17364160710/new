import Foundation

struct Vehicle: Identifiable, Equatable {
    var vin: String
    var name: String
    var plate: String?
    var model: String?
    var imageURL: String?
    var tspId: String?
    var isDefault: Bool

    var id: String { vin }
}

struct VehicleDetail: Equatable {
    var vin: String
    var range: Int?
    var battery: Int?
    var isLocked: Bool?
    var isCharging: Bool?
    var tirePressure: String?
    var mileage: Int?
    var updatedAt: Date?
    var raw: [String: Any] = [:]

    static func == (l: VehicleDetail, r: VehicleDetail) -> Bool {
        l.vin == r.vin && l.range == r.range && l.battery == r.battery
            && l.isLocked == r.isLocked && l.isCharging == r.isCharging
            && l.mileage == r.mileage
    }
}

@MainActor
final class VehicleService: ObservableObject {
    @Published var vehicles: [Vehicle] = []
    @Published var current: Vehicle?
    @Published var detail: VehicleDetail?
    @Published var isBusy = false
    @Published var errorText: String?
    @Published var lastDebug = ""

    private let api = APIClient.shared

    // MARK: 车辆列表

    func loadVehicles() async throws {
        isBusy = true
        errorText = nil
        defer { isBusy = false }

        let raw = try await api.get(Endpoints.vehicleList)
        lastDebug = String(describing: raw).prefix(500).description
        vehicles = parseVehicles(raw)
        if current == nil || !vehicles.contains(where: { $0.vin == current?.vin }) {
            current = vehicles.first(where: { $0.isDefault }) ?? vehicles.first
        }
    }

    private func parseVehicles(_ raw: Any) -> [Vehicle] {
        var list: [[String: Any]] = []

        func walk(_ node: Any?) {
            guard let node = node else { return }
            if let arr = node as? [[String: Any]] {
                list = arr
                return
            }
            if let dict = node as? [String: Any] {
                for key in ["list", "records", "rows", "content", "items", "carList", "vehicleList", "data"] {
                    if let arr = dict[key] as? [[String: Any]] {
                        list = arr
                        return
                    }
                    if let sub = dict[key] as? [String: Any] {
                        walk(sub)
                        if !list.isEmpty { return }
                    }
                }
            }
        }
        if let dict = raw as? [String: Any] {
            walk(dict["data"] ?? dict)
        }

        return list.compactMap { item -> Vehicle? in
            let vin = item.str("vin", default: nil)
                ?? item.str("VIN", default: nil)
                ?? item.str("vehicleVin", default: nil)
                ?? item.str("carVin", default: nil)
            guard let v = vin, !v.isEmpty else { return nil }

            let name = item.str("carName", default: nil)
                ?? item.str("vehicleName", default: nil)
                ?? item.str("nickName", default: nil)
                ?? item.str("modelName", default: nil)
                ?? "我的车"

            let def = (item.intOr("isDefault", default: nil) ?? item.intOr("defaultFlag", default: nil) ?? 0) == 1

            return Vehicle(
                vin: v,
                name: name,
                plate: item.str("plateNumber", default: nil) ?? item.str("plateNo", default: nil),
                model: item.str("modelName", default: nil) ?? item.str("vehicleType", default: nil),
                imageURL: item.str("coverImage", default: nil) ?? item.str("image", default: nil),
                tspId: item.str("tspId", default: nil) ?? item.str("tspUserId", default: nil),
                isDefault: def
            )
        }
    }

    func select(_ vehicle: Vehicle) {
        current = vehicle
        detail = nil
    }

    // MARK: 车辆状态

    func loadDetail(vin: String) async throws {
        isBusy = true
        errorText = nil
        defer { isBusy = false }

        var merged: [String: Any] = [:]

        // 先拿基础车况
        if let raw = try? await api.get(Endpoints.tspVehicleInfo, query: ["vin": vin]),
           let dict = raw as? [String: Any] {
            merged.merge(flatten(dict))
            lastDebug = String(describing: raw).prefix(500).description
        }

        // 再补一次车辆详情（含 TSP 绑定信息）
        if let raw = try? await api.get(Endpoints.carInfo, query: ["vin": vin]),
           let dict = raw as? [String: Any] {
            merged.merge(flatten(dict))
        }

        var d = VehicleDetail(vin: vin, range: nil, battery: nil, isLocked: nil,
                              isCharging: nil, tirePressure: nil, mileage: nil,
                              updatedAt: Date(), raw: merged)

        d.range = pickInt(merged, ["endurance", "remainRange", "range", "evRange",
                                   "fuelRange", "mileageRange", "surplusMileage", "batteryRange"])
        d.battery = pickInt(merged, ["soc", "batterySoc", "powerPercent", "batteryPercent",
                                     "electricQuantity", "batteryLevel", "socValue"])
        d.mileage = pickInt(merged, ["totalMileage", "odometer", "mileage", "totalMile"])

        if let lock = pickAny(merged, ["lockStatus", "doorLockStatus", "lockState", "carLockStatus"]) {
            d.isLocked = interpretLock(lock)
        }
        if let chg = pickAny(merged, ["chargeStatus", "chargingStatus", "chargeState"]) {
            d.isCharging = interpretCharging(chg)
        }

        let tp = ["tyrePressure", "tirePressure", "tirePressureValue", "tyrePressureValue"]
            .compactMap { merged[$0] }
            .compactMap { "\($0)" }
            .first
        d.tirePressure = tp

        detail = d
    }

    private func flatten(_ dict: [String: Any]) -> [String: Any] {
        var out: [String: Any] = [:]
        for (k, v) in dict {
            if let sub = v as? [String: Any] {
                out.merge(flatten(sub))
            } else {
                out[k] = v
            }
        }
        return out
    }

    private func pickAny(_ dict: [String: Any], _ keys: [String]) -> Any? {
        for k in keys where dict[k] != nil { return dict[k] }
        return nil
    }

    private func pickInt(_ dict: [String: Any], _ keys: [String]) -> Int? {
        for k in keys {
            if let i = dict[k] as? Int { return i }
            if let d = dict[k] as? Double { return Int(d) }
            if let s = dict[k] as? String, let i = Int(s) { return i }
            if let n = dict[k] as? NSNumber { return n.intValue }
        }
        return nil
    }

    /// 车厂状态码常见约定：1=已锁 0=未锁，也可能是 "LOCKED"/"UNLOCKED"
    private func interpretLock(_ v: Any) -> Bool? {
        if let s = v as? String {
            let u = s.uppercased()
            if u.contains("UNLOCK") || u == "0" || u == "OPEN" { return false }
            if u.contains("LOCK") || u == "1" || u == "CLOSE" { return true }
            return nil
        }
        if let i = v as? Int { return i == 1 }
        if let b = v as? Bool { return b }
        return nil
    }

    private func interpretCharging(_ v: Any) -> Bool? {
        if let s = v as? String {
            let u = s.uppercased()
            if u.contains("NOT") || u.contains("NONE") { return false }
            if u.contains("CHARG") || u == "1" { return true }
            return nil
        }
        if let i = v as? Int { return i > 0 }
        if let b = v as? Bool { return b }
        return nil
    }
}

// MARK: - 取值辅助

extension Dictionary where Key == String, Value == Any {
    func str(_ key: String, default def: String?) -> String? {
        if let s = self[key] as? String, !s.isEmpty { return s }
        if let n = self[key] as? NSNumber { return n.stringValue }
        return def
    }

    func intOr(_ key: String, default def: Int?) -> Int? {
        if let i = self[key] as? Int { return i }
        if let s = self[key] as? String, let i = Int(s) { return i }
        if let n = self[key] as? NSNumber { return n.intValue }
        return def
    }
}
