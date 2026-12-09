import ComposableArchitecture
import Foundation
import StatisticsFeature
import TransactionEditorFeature

/// [통계] 탭 — 루트 통계. 빈 상태에서 바로 기록할 수 있게 입력 화면을 쌓는다
@Reducer
struct StatisticsTabCoordinator {
    @ObservableState
    struct State: Equatable {
        var root: StatisticsFeature.State
        var stack = AppPathStack.State()

        init(today: Date) {
            self.root = StatisticsFeature.State(today: today)
        }
    }

    enum Action {
        case root(StatisticsFeature.Action)
        case stack(AppPathStack.Action)
        case delegate(TabEvent)
    }

    @Dependency(\.date.now) var now

    var body: some ReducerOf<Self> {
        Scope(state: \.root, action: \.root) {
            StatisticsFeature()
        }
        Scope(state: \.stack, action: \.stack) {
            AppPathStack()
        }
        Reduce { state, action in
            switch action {
            case .root(.delegate(.addTransaction)):
                state.stack.path.append(.transactionEditor(TransactionEditorFeature.State(date: now)))
                return .none

            case let .stack(.delegate(.event(event))):
                return .send(.delegate(event))

            case .root, .stack, .delegate:
                return .none
            }
        }
    }
}
