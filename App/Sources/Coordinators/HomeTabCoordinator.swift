import ComposableArchitecture
import Domain
import Foundation
import HomeFeature
import TransactionEditorFeature
import TransactionListFeature

/// [홈] 탭 — 루트 홈 위에 거래 입력·지출 리스트·고정 지출을 쌓는다
@Reducer
struct HomeTabCoordinator {
    @ObservableState
    struct State: Equatable {
        var root: HomeFeature.State
        var stack = AppPathStack.State()

        init(today: Date) {
            self.root = HomeFeature.State(today: today)
        }
    }

    enum Action {
        case root(HomeFeature.Action)
        case stack(AppPathStack.Action)
        case delegate(TabEvent)
    }

    @Dependency(\.date.now) var now

    var body: some ReducerOf<Self> {
        Scope(state: \.root, action: \.root) {
            HomeFeature()
        }
        Scope(state: \.stack, action: \.stack) {
            AppPathStack()
        }
        Reduce { state, action in
            switch action {
            case let .root(.delegate(.addTransaction(day))):
                state.stack.path.append(.transactionEditor(TransactionEditorFeature.State(date: day.settingTime(from: now))))
                return .none

            case let .root(.delegate(.editTransaction(transaction))):
                state.stack.path.append(.transactionEditor(TransactionEditorFeature.State(transaction: transaction)))
                return .none

            case .root(.delegate(.open(.transactionList))):
                state.stack.path.append(.transactionList(TransactionListFeature.State(month: state.root.month, today: now)))
                return .none

            case .root(.delegate(.open(.fixedExpense))):
                state.stack.path.append(.comingSoon(ComingSoonFeature.State(title: "고정 지출")))
                return .none

            case let .stack(.delegate(.returnedToRoot(transaction))):
                // 기획서: 홈에서 저장하면 홈으로 돌아와 저장한 날을 보여준다
                return .send(.root(.transactionSaved(on: transaction.date)))

            case let .stack(.delegate(.event(event))):
                return .send(.delegate(event))

            case .root, .stack, .delegate:
                return .none
            }
        }
    }
}
