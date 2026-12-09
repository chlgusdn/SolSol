import Clients
import ComposableArchitecture
import Core
import Domain
import Foundation
import OSLog
import OnboardingFeature

/// 루트 Reducer — 탭 선택과 탭에 속하지 않는 전역 일(시간 동기화, 온보딩, 토스트, 예산 알림)을 맡는다
@Reducer
struct AppFeature {
    @ObservableState
    struct State: Equatable {
        /// 온보딩 완료 여부를 확인하는 중 (확인 전에는 홈을 보여주지 않는다)
        var isCheckingOnboarding = true
        /// 첫 실행이면 온보딩을 보여준다
        var onboarding: OnboardingFeature.State?
        var selectedTab: AppTab = .home
        /// 탭 루트 화면은 처음에 한 번 만들고 탭을 오가도 유지한다
        var home: HomeTabCoordinator.State
        var statistics: StatisticsTabCoordinator.State
        var budget: BudgetTabCoordinator.State
        var settings: SettingsTabCoordinator.State
        var toast: String?
        /// 방금 넘은 텅장방지 단계와 알림 횟수 (햅틱 트리거)
        var budgetAlert: BudgetStatus?
        var budgetAlertCount = 0

        init(today: Date, appVersion: String = "1.0.0") {
            self.home = HomeTabCoordinator.State(today: today)
            self.statistics = StatisticsTabCoordinator.State(today: today)
            self.budget = BudgetTabCoordinator.State(today: today)
            self.settings = SettingsTabCoordinator.State(appVersion: appVersion)
        }
    }

    enum Action: BindableAction {
        case binding(BindingAction<State>)
        /// 탭 바를 눌렀을 때. 이미 선택된 탭이면 그 탭의 첫 화면으로 돌아간다
        case tabTapped(AppTab)
        case onAppear
        case scenePhaseBecameActive
        case timeSynced(Date?)
        case onboardingStatusLoaded(isCompleted: Bool)
        case budgetAlertRaised(BudgetStatus)
        case onboarding(OnboardingFeature.Action)
        case home(HomeTabCoordinator.Action)
        case statistics(StatisticsTabCoordinator.Action)
        case budget(BudgetTabCoordinator.Action)
        case settings(SettingsTabCoordinator.Action)
    }

    @Dependency(\.timeSyncClient) var timeSyncClient
    @Dependency(\.settingsClient) var settingsClient
    @Dependency(\.date.now) var now
    @Dependency(\.budgetClient) var budgetClient
    @Dependency(\.transactionClient) var transactionClient

    var body: some ReducerOf<Self> {
        BindingReducer()
        Scope(state: \.home, action: \.home) {
            HomeTabCoordinator()
        }
        Scope(state: \.statistics, action: \.statistics) {
            StatisticsTabCoordinator()
        }
        Scope(state: \.budget, action: \.budget) {
            BudgetTabCoordinator()
        }
        Scope(state: \.settings, action: \.settings) {
            SettingsTabCoordinator()
        }
        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            case let .tabTapped(tab):
                guard tab == state.selectedTab else {
                    state.selectedTab = tab
                    return .none
                }
                switch tab {
                case .home: state.home.stack.path.removeAll()
                case .statistics: state.statistics.stack.path.removeAll()
                case .budget: state.budget.stack.path.removeAll()
                case .settings: state.settings.stack.path.removeAll()
                }
                return .none

            case .onAppear:
                return .merge(
                    syncTime(),
                    .run { [settingsClient] send in
                        await send(.onboardingStatusLoaded(isCompleted: try await settingsClient.isOnboardingCompleted()))
                    } catch: { error, send in
                        // 확인에 실패하면 온보딩으로 사용자를 막지 않고 홈을 보여준다
                        Logger.app.error("온보딩 상태 확인 실패: \(error.localizedDescription)")
                        await send(.onboardingStatusLoaded(isCompleted: true))
                    }
                )

            case .scenePhaseBecameActive:
                return .merge(syncTime(), .send(.home(.root(.sceneBecameActive))))

            case .timeSynced:
                return .none

            case let .onboardingStatusLoaded(isCompleted):
                state.isCheckingOnboarding = false
                state.onboarding = isCompleted ? nil : OnboardingFeature.State()
                return .none

            case .onboarding(.delegate(.completed)):
                state.onboarding = nil
                return .none

            case let .budgetAlertRaised(status):
                state.budgetAlert = status
                state.budgetAlertCount += 1
                // 저장 토스트보다 텅장방지 알림이 더 중요하다
                state.toast = status.alertMessage
                return .none

            case let .home(.delegate(event)),
                 let .statistics(.delegate(event)),
                 let .budget(.delegate(event)),
                 let .settings(.delegate(event)):
                return handle(event, state: &state)

            case .onboarding, .home, .statistics, .budget, .settings:
                return .none
            }
        }
        .ifLet(\.onboarding, action: \.onboarding) {
            OnboardingFeature()
        }
    }

    private func handle(_ event: TabEvent, state: inout State) -> Effect<Action> {
        switch event {
        case let .transactionSaved(transaction, isNew):
            let kind = transaction.type == .income ? "수익" : "지출"
            state.toast = isNew ? "\(kind)을 저장했어요" : "\(kind)을 수정했어요"
            return transaction.type == .expense ? checkBudgetAlert(for: transaction.date) : .none

        case .budgetSaved:
            state.toast = "예산을 저장했어요"
            return .none

        case .dataReset:
            state.home.stack.path.removeAll()
            state.statistics.stack.path.removeAll()
            state.budget.stack.path.removeAll()
            state.settings.stack.path.removeAll()
            state.selectedTab = .home
            state.budgetAlert = nil
            state.toast = "데이터를 초기화했어요"
            return .none
        }
    }

    /// 지출 저장으로 경고·위험·초과 선을 새로 넘었으면 예산마다 단계별로 한 번 알린다.
    /// 예산 기간 밖 지출은 선을 넘게 할 수 없으므로 확인하지 않는다
    private func checkBudgetAlert(for date: Date) -> Effect<Action> {
        let today = now
        return .run { [budgetClient, transactionClient] send in
            guard let budget = try await budgetClient.fetch(), !budget.isExpired(at: today) else { return }
            let period = budget.period()
            guard period.start <= date, date < period.end else { return }
            let spent = try await transactionClient.fetchSummary(interval: period).expense
            let status = budget.status(spent: spent)
            // 확인이 동시에 돌아도 단계를 실제로 올린 쪽만 알린다
            guard status != .safe, try await budgetClient.raiseNotifiedStatus(status: status, budget: budget) else { return }
            await send(.budgetAlertRaised(status))
        } catch: { error, _ in
            // 알림 확인 실패가 저장 흐름을 막으면 안 된다
            Logger.app.error("텅장방지 알림 확인 실패: \(error.localizedDescription)")
        }
    }

    private func syncTime() -> Effect<Action> {
        .run { [timeSyncClient] send in
            await send(.timeSynced(await timeSyncClient.sync()))
        }
    }
}
