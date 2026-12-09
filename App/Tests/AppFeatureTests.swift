import Clients
import ComposableArchitecture
import Domain
import Foundation
import OnboardingFeature
import Testing
@testable import SolSol

@MainActor
struct AppFeatureTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let calendar = Calendar.current

    private func transaction(_ type: TransactionType, amount: Int = 5_000, dayOffset: Int = 0) -> Domain.Transaction {
        Domain.Transaction(
            id: UUID(1), type: type, amount: amount,
            category: type == .income ? .Default.income : .Default.food,
            title: "거래", date: calendar.date(byAdding: .day, value: dayOffset, to: now)!
        )
    }

    @Test func init_startsOnHomeTab_withEveryTabRootReady() {
        let state = AppFeature.State(today: now)

        #expect(state.selectedTab == .home)
        #expect(state.home.stack.path.isEmpty)
        #expect(state.statistics.root == .init(today: now))
        #expect(state.budget.root == .init(today: now))
    }

    @Test func tabSelection_keepsEachTabState() async {
        var initialState = AppFeature.State(today: now)
        initialState.home.stack.path.append(.comingSoon(ComingSoonFeature.State(title: "고정 지출")))
        let store = TestStore(initialState: initialState) { AppFeature() }

        await store.send(.tabTapped(.budget)) { $0.selectedTab = .budget }
        await store.send(.tabTapped(.home)) { $0.selectedTab = .home }
        #expect(store.state.home.stack.path.count == 1)
    }

    @Test func reTappingSelectedTab_popsOnlyThatTabToRoot() async {
        var initialState = AppFeature.State(today: now)
        initialState.home.stack.path.append(.comingSoon(ComingSoonFeature.State(title: "고정 지출")))
        initialState.home.stack.path.append(.comingSoon(ComingSoonFeature.State(title: "하위")))
        initialState.budget.stack.path.append(.comingSoon(ComingSoonFeature.State(title: "예산 하위")))
        let store = TestStore(initialState: initialState) { AppFeature() }

        await store.send(.tabTapped(.home)) { $0.home.stack.path.removeAll() }
        #expect(store.state.budget.stack.path.count == 1)

        await store.send(.tabTapped(.budget)) { $0.selectedTab = .budget }
        await store.send(.tabTapped(.budget)) { $0.budget.stack.path.removeAll() }
        // 이미 첫 화면이면 아무것도 바뀌지 않는다
        await store.send(.tabTapped(.budget))
    }

    @Test func transactionSaved_showsToastByTypeAndMode() async {
        let store = TestStore(initialState: AppFeature.State(today: now)) {
            AppFeature()
        } withDependencies: {
            $0.date = .constant(now)
            $0.budgetClient.fetch = { nil }
        }

        await store.send(.home(.delegate(.transactionSaved(transaction(.expense), isNew: true)))) {
            $0.toast = "지출을 저장했어요"
        }
        await store.send(.statistics(.delegate(.transactionSaved(transaction(.income), isNew: true)))) {
            $0.toast = "수익을 저장했어요"
        }
        await store.send(.budget(.delegate(.transactionSaved(transaction(.expense), isNew: false)))) {
            $0.toast = "지출을 수정했어요"
        }
    }

    @Test func budgetSaved_showsToast() async {
        let store = TestStore(initialState: AppFeature.State(today: now)) { AppFeature() }

        await store.send(.home(.delegate(.budgetSaved))) {
            $0.toast = "예산을 저장했어요"
        }
    }

    @Test func dataReset_clearsAllTabStacks_switchesToHome_andShowsToast() async {
        var initialState = AppFeature.State(today: now)
        initialState.isCheckingOnboarding = false
        initialState.selectedTab = .settings
        initialState.budgetAlert = .danger
        initialState.home.stack.path.append(.comingSoon(ComingSoonFeature.State(title: "고정 지출")))
        initialState.statistics.stack.path.append(.comingSoon(ComingSoonFeature.State(title: "통계 하위")))
        initialState.budget.stack.path.append(.comingSoon(ComingSoonFeature.State(title: "예산 하위")))
        initialState.settings.stack.path.append(.comingSoon(ComingSoonFeature.State(title: "설정 하위")))
        let store = TestStore(initialState: initialState) { AppFeature() }

        await store.send(.settings(.delegate(.dataReset))) {
            $0.home.stack.path.removeAll()
            $0.statistics.stack.path.removeAll()
            $0.budget.stack.path.removeAll()
            $0.settings.stack.path.removeAll()
            $0.selectedTab = .home
            $0.budgetAlert = nil
            $0.toast = "데이터를 초기화했어요"
        }
        // 온보딩 완료 상태는 그대로 유지한다
        #expect(store.state.onboarding == nil)
    }

    @Test func expenseSave_crossingWarning_raisesAlertOnce_withToastAndHaptic() async {
        let budget = Budget.suggested(
            amount: 100_000,
            startDate: calendar.date(byAdding: .day, value: -5, to: now)!,
            dueDate: calendar.date(byAdding: .day, value: 5, to: now)!
        )
        let notified = LockIsolated<BudgetStatus?>(nil)
        let expense = transaction(.expense, amount: 80_000)
        let store = TestStore(initialState: AppFeature.State(today: now)) {
            AppFeature()
        } withDependencies: {
            $0.date = .constant(now)
            $0.budgetClient.fetch = { budget }
            $0.budgetClient.raiseNotifiedStatus = { status, _ in
                notified.withValue { current in
                    guard status.newAlert(since: current) != nil else { return false }
                    current = status
                    return true
                }
            }
            $0.transactionClient.fetchSummary = { _ in TransactionSummary(expense: 80_000) }
        }

        await store.send(.budget(.delegate(.transactionSaved(expense, isNew: true)))) {
            $0.toast = "지출을 저장했어요"
        }
        await store.receive(\.budgetAlertRaised, .warning) {
            $0.budgetAlert = .warning
            $0.budgetAlertCount = 1
            $0.toast = "경고 금액을 넘었어요. 지출에 주의해요"
        }
        #expect(notified.value == .warning)

        // 같은 단계는 다시 알리지 않는다
        await store.send(.home(.delegate(.transactionSaved(expense, isNew: false)))) {
            $0.toast = "지출을 수정했어요"
        }
    }

    @Test func incomeSave_orExpenseOutsideBudgetPeriod_doesNotCheckAlert() async {
        let budget = Budget.suggested(
            amount: 100_000,
            startDate: calendar.date(byAdding: .day, value: -5, to: now)!,
            dueDate: calendar.date(byAdding: .day, value: 5, to: now)!
        )
        let store = TestStore(initialState: AppFeature.State(today: now)) {
            AppFeature()
        } withDependencies: {
            $0.date = .constant(now)
            // 수입은 확인하지 않고, 기간 밖 지출은 합계를 조회하지 않는다 (호출되면 unimplemented로 실패)
            $0.budgetClient.fetch = { budget }
        }

        await store.send(.home(.delegate(.transactionSaved(transaction(.income, amount: 3_000_000), isNew: false)))) {
            $0.toast = "수익을 수정했어요"
        }
        await store.send(.home(.delegate(.transactionSaved(transaction(.expense, amount: 500_000, dayOffset: -40), isNew: false)))) {
            $0.toast = "지출을 수정했어요"
        }
    }

    @Test func expenseSave_expiredBudget_noAlert() async {
        let expired = Budget.suggested(
            amount: 100_000,
            startDate: calendar.date(byAdding: .day, value: -30, to: now)!,
            dueDate: calendar.date(byAdding: .day, value: -1, to: now)!
        )
        let store = TestStore(initialState: AppFeature.State(today: now)) {
            AppFeature()
        } withDependencies: {
            $0.date = .constant(now)
            $0.budgetClient.fetch = { expired }
        }

        await store.send(.home(.delegate(.transactionSaved(transaction(.expense, amount: 500_000), isNew: false)))) {
            $0.toast = "지출을 수정했어요"
        }
    }

    @Test func onAppear_firstLaunch_showsOnboarding_thenHomeAfterCompletion() async {
        let store = TestStore(initialState: AppFeature.State(today: now)) {
            AppFeature()
        } withDependencies: {
            $0.timeSyncClient.sync = { nil }
            $0.settingsClient.isOnboardingCompleted = { false }
            $0.settingsClient.completeOnboarding = {}
        }

        // 시간 동기화와 온보딩 확인은 병렬로 실행되어 받는 순서가 정해져 있지 않다
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.send(.onAppear)
        await store.receive(\.onboardingStatusLoaded) {
            $0.isCheckingOnboarding = false
            $0.onboarding = OnboardingFeature.State()
        }
        await store.finish()
        await store.skipReceivedActions(strict: false)
        store.exhaustivity = .on

        await store.send(\.onboarding.skipButtonTapped) { $0.onboarding?.isCompleting = true }
        await store.receive(\.onboarding.completionSaved)
        await store.receive(\.onboarding.delegate.completed) { $0.onboarding = nil }
    }

    @Test func onAppear_returningUser_skipsOnboarding() async {
        let store = TestStore(initialState: AppFeature.State(today: now)) {
            AppFeature()
        } withDependencies: {
            $0.timeSyncClient.sync = { self.now }
            $0.settingsClient.isOnboardingCompleted = { true }
        }

        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.send(.onAppear)
        await store.receive(\.onboardingStatusLoaded) { $0.isCheckingOnboarding = false }
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(store.state.onboarding == nil)
    }

    @Test func onAppear_statusCheckFails_showsHome() async {
        struct Failure: Error {}
        let store = TestStore(initialState: AppFeature.State(today: now)) {
            AppFeature()
        } withDependencies: {
            $0.timeSyncClient.sync = { nil }
            $0.settingsClient.isOnboardingCompleted = { throw Failure() }
        }

        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.send(.onAppear)
        await store.receive(\.onboardingStatusLoaded) { $0.isCheckingOnboarding = false }
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(store.state.onboarding == nil)
    }

    @Test func scenePhaseActive_syncsTimeAndRefreshesHome_withoutRecheckingOnboarding() async {
        let store = TestStore(initialState: AppFeature.State(today: now)) {
            AppFeature()
        } withDependencies: {
            $0.date = .constant(now)
            $0.timeSyncClient.sync = { self.now }
        }

        await store.send(.scenePhaseBecameActive)
        await store.receive(\.home.root.sceneBecameActive)
        await store.receive(\.timeSynced)
    }
}
