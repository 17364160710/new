import SwiftUI
import UIKit

@main
struct CheryRemoteApp: App {
    @StateObject private var vm = ControlViewModel()
    @StateObject private var status = StatusStore()
    @StateObject private var auth = AuthService()
    @StateObject private var vehicles = VehicleService()

    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(red: 0.047, green: 0.058, blue: 0.078, alpha: 1)
        appearance.shadowColor = UIColor.white.withAlphaComponent(0.08)

        let item = appearance.stackedLayoutAppearance
        item.normal.iconColor = UIColor.white.withAlphaComponent(0.40)
        item.normal.titleTextAttributes = [.foregroundColor: UIColor.white.withAlphaComponent(0.40)]
        item.selected.iconColor = UIColor(red: 0.902, green: 0.153, blue: 0.204, alpha: 1)
        item.selected.titleTextAttributes = [.foregroundColor: UIColor(red: 0.902, green: 0.153, blue: 0.204, alpha: 1)]

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(vm)
                .environmentObject(status)
                .environmentObject(auth)
                .environmentObject(vehicles)
                .preferredColorScheme(.dark)
                .tint(Palette.accent)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var vm: ControlViewModel
    @EnvironmentObject private var status: StatusStore
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var vehicles: VehicleService

    @State private var tab = 0

    var body: some View {
        Group {
            if auth.isLoggedIn {
                mainTabs
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut(duration: 0.22), value: auth.isLoggedIn)
    }

    private var mainTabs: some View {
        TabView(selection: $tab) {
            GarageView()
                .tabItem { Label("车辆", systemImage: "car.fill") }
                .tag(0)

            ControlDeckView()
                .tabItem { Label("控制", systemImage: "slider.horizontal.3") }
                .tag(1)

            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
                .tag(2)
        }
        .task(id: auth.isLoggedIn) {
            guard auth.isLoggedIn else { return }
            await refreshAll()
        }
        .sheet(isPresented: $vm.showOnboarding) {
            OnboardingView()
                .environmentObject(vm)
                .environmentObject(StatusStore())
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func refreshAll() async {
        await auth.refreshIfNeeded()
        do {
            try await vehicles.loadVehicles()
            if let v = vehicles.current {
                try await vehicles.loadDetail(vin: v.vin)
            }
            status.apply(vehicle: vehicles.current, detail: vehicles.detail)
        } catch {
            vehicles.errorText = error.localizedDescription
        }
    }
}
