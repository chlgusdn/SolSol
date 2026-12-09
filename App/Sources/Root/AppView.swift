import ComposableArchitecture
import DesignSystem
import Domain
import OnboardingFeature
import SwiftUI

struct AppView: View {
    @Bindable var store: StoreOf<AppFeature>
    @Environment(\.scenePhase) private var scenePhase

    init(store: StoreOf<AppFeature>) {
        self.store = store
        // SwiftUI TabView는 선택하지 않은 탭 색을 바꾸는 API가 없다
        UITabBar.appearance().unselectedItemTintColor = DesignSystemAsset.inactive.color
    }

    var body: some View {
        // Group은 수정자를 조건부 자식마다 붙여 화면이 바뀔 때마다 onAppear가 다시 실행된다 — 안정적인 컨테이너에 붙인다
        ZStack {
            if store.isCheckingOnboarding {
                DesignSystemAsset.background.swiftUIColor.ignoresSafeArea()
            } else if let onboardingStore = store.scope(state: \.onboarding, action: \.onboarding) {
                OnboardingView(store: onboardingStore)
                    .transition(.opacity)
            } else {
                tabs
                    .transition(.opacity)
            }
        }
        .animation(.sd.standard, value: store.onboarding == nil)
        .tint(DesignSystemAsset.primaryStrong.swiftUIColor)
        .onAppear { store.send(.onAppear) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.send(.scenePhaseBecameActive) }
        }
    }

    private var tabs: some View {
        // 선택된 탭을 다시 누른 것도 알아야 해서 바인딩 대신 액션으로 보낸다
        TabView(selection: Binding(get: { store.selectedTab }, set: { store.send(.tabTapped($0)) })) {
            Tab("홈", systemImage: SDIcon.calendar.systemName, value: AppTab.home) {
                HomeTabCoordinatorView(store: store.scope(state: \.home, action: \.home))
            }
            Tab("통계", systemImage: SDIcon.barChart.systemName, value: AppTab.statistics) {
                StatisticsTabCoordinatorView(store: store.scope(state: \.statistics, action: \.statistics))
            }
            Tab("예산", systemImage: SDIcon.savings.systemName, value: AppTab.budget) {
                BudgetTabCoordinatorView(store: store.scope(state: \.budget, action: \.budget))
            }
            Tab("설정", systemImage: SDIcon.settings.systemName, value: AppTab.settings) {
                SettingsTabCoordinatorView(store: store.scope(state: \.settings, action: \.settings))
            }
        }
        // 토스트·예산 알림은 TabView 바깥에 둔다 — 탭이 바뀌어도 보인다
        .sdToast($store.toast)
        .sdHapticPattern(hapticPattern, trigger: store.budgetAlertCount)
    }

    private var hapticPattern: SDHapticPattern? {
        switch store.budgetAlert {
        case .warning: .warning
        case .danger, .exceeded: .danger
        case .safe, nil: nil
        }
    }
}
