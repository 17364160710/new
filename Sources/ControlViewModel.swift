import SwiftUI
import Combine
import UIKit

@MainActor
final class ControlViewModel: ObservableObject {
    @Published var running: Set<String> = []
    @Published var toast: String?
    @Published var toastIsError = false
    @Published var lastCommand: VehicleCommand?
    @Published var recent: [VehicleCommand] = []
    @Published var showOnboarding = false
    @Published var requireConfirm = true

    private let executor: ControlExecutor = ShortcutExecutor()
    private var toastTask: Task<Void, Never>?
    private let onboardKey = "chery.hasOnboarded"
    private let confirmKey = "chery.requireConfirm"

    var executorKind: String { executor.kind }

    init() {
        showOnboarding = !UserDefaults.standard.bool(forKey: onboardKey)
        if UserDefaults.standard.object(forKey: confirmKey) != nil {
            requireConfirm = UserDefaults.standard.bool(forKey: confirmKey)
        }
    }

    func setRequireConfirm(_ value: Bool) {
        requireConfirm = value
        UserDefaults.standard.set(value, forKey: confirmKey)
    }

    func finishOnboarding() {
        UserDefaults.standard.set(true, forKey: onboardKey)
        showOnboarding = false
    }

    func run(_ command: VehicleCommand) {
        guard !running.contains(command.id) else { return }
        running.insert(command.id)
        Haptic.tap()

        Task {
            let result = await executor.execute(command)
            running.remove(command.id)
            lastCommand = command
            recent.removeAll { $0.id == command.id }
            recent.insert(command, at: 0)
            if recent.count > 8 { recent.removeLast(recent.count - 8) }

            switch result {
            case .success:
                Haptic.success()
                flash("已发送 · \(command.title)", error: false)
            case .failure(let err):
                Haptic.error()
                flash(err.errorDescription ?? "执行失败", error: true)
            }
        }
    }

    private func flash(_ text: String, error: Bool) {
        toastTask?.cancel()
        toast = text
        toastIsError = error
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if !Task.isCancelled { toast = nil }
        }
    }
}
