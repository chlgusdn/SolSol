import BudgetFeature
import ComposableArchitecture
import Foundation
import TransactionEditorFeature

/// [예산] 탭 — 루트 텅장방지 위에 예산 설정·지출 입력을 쌓는다
@Reducer
struct BudgetTabCoordinator {
    @ObservableState
    struct State: Equatable {
        var root: BudgetStatusFeature.State
        var stack = AppPathStack.State()

        init(today: Date) {
            self.root = BudgetStatusFeature.State(today: today)
        }
    }

    enum Action {
        case root(BudgetStatusFeature.Action)
        case stack(AppPathStack.Action)
        case delegate(TabEvent)
    }

    @Dependency(\.date.now) var now

    var body: some ReducerOf<Self> {
        Scope(state: \.root, action: \.root) {
            BudgetStatusFeature()
        }
        Scope(state: \.stack, action: \.stack) {
            AppPathStack()
        }
        Reduce { state, action in
            switch action {
            case .root(.delegate(.openSettings)):
                state.stack.path.append(.budgetSettings(BudgetSettingsFeature.State(today: now)))
                return .none

            case .root(.delegate(.addExpense)):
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
