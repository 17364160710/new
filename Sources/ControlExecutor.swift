import Foundation
import UIKit

enum ControlError: LocalizedError {
    case shortcutUnavailable
    case openFailed
    case notConfigured(String)
    case api(String)

    var errorDescription: String? {
        switch self {
        case .shortcutUnavailable:
            return "未检测到「快捷指令」App"
        case .openFailed:
            return "无法唤起快捷指令"
        case .notConfigured(let name):
            return "快捷指令「\(name)」尚未创建"
        case .api(let msg):
            return msg
        }
    }
}

/// 控制层抽象。现在用快捷指令桥接，抓到车控 API 签名后换成 APIExecutor，UI 不动。
protocol ControlExecutor: AnyObject {
    var kind: String { get }
    func execute(_ command: VehicleCommand) async -> Result<Void, ControlError>
}

/// 通过 shortcuts://run-shortcut 触发原 App 的 Siri Intent（后台执行，不打开原 App）
final class ShortcutExecutor: ControlExecutor {
    let kind = "快捷指令"

    private let enabledKey = "chery.enabled.shortcuts"
    private let defaults = UserDefaults(suiteName: "group.com.stiker.cheryremote") ?? .standard

    var enabledShortcuts: Set<String> {
        get { Set(defaults.stringArray(forKey: enabledKey) ?? []) }
        set { defaults.set(Array(newValue), forKey: enabledKey) }
    }

    func markEnabled(_ name: String) {
        var s = enabledShortcuts
        s.insert(name)
        enabledShortcuts = s
    }

    func execute(_ command: VehicleCommand) async -> Result<Void, ControlError> {
        let name = command.shortcutName
        guard let encoded = name.addingPercentEncoding(withAllowedCharacters: .alphanumerics) else {
            return .failure(.openFailed)
        }
        guard let url = URL(string: "shortcuts://run-shortcut?name=\(encoded)") else {
            return .failure(.openFailed)
        }
        guard UIApplication.shared.canOpenURL(url) else {
            return .failure(.shortcutUnavailable)
        }
        let opened = await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            UIApplication.shared.open(url, options: [:]) { ok in cont.resume(returning: ok) }
        }
        if opened {
            markEnabled(name)
            return .success(())
        }
        return .failure(.notConfigured(name))
    }
}

/// 预留：直连车控 API（需逆向 NTSP 指令签名后填充）
final class APIExecutor: ControlExecutor {
    let kind = "直连"

    func execute(_ command: VehicleCommand) async -> Result<Void, ControlError> {
        .failure(.api("直连通道尚未接入，请使用快捷指令模式"))
    }
}
