import ComposableArchitecture
import Domain
import Foundation

/// 탭 하나의 push 스택. 네 탭이 같은 타입을 쓰므로 어느 탭에 쌓이든 같은 화면은 같은 규칙으로 이동한다.
/// 기능별 규칙은 `AppPath+<기능>.swift`에 둔다
@Reducer
struct AppPathStack {
    @ObservableState
    struct State: Equatable {
        var path = StackState<AppPath.State>()
    }

    enum Action {
        case path(StackActionOf<AppPath>)
        case transactionSaveTransitionFinished(editor: StackElementID, transaction: Domain.Transaction, isNew: Bool)
        case budgetSaveTransitionFinished(settings: StackElementID)
        case delegate(Delegate)

        @CasePathable
        enum Delegate: Equatable, Sendable {
            /// 탭 바깥(`AppFeature`)이 처리할 일
            case event(TabEvent)
            /// 새 거래를 저장하고 탭 루트로 돌아왔다 — 루트가 그 거래를 보여준다
            case returnedToRoot(afterSaving: Domain.Transaction)
        }
    }

    @Dependency(\.date.now) var now
    @Dependency(\.continuousClock) var clock

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .path(.element(id, .transactionEditor(.delegate(delegate)))):
                return transactionEditorDelegate(delegate, from: id, state: &state)

            case let .path(.element(id, .transactionDetail(.delegate(delegate)))):
                return transactionDetailDelegate(delegate, from: id, state: &state)

            case let .path(.element(_, .transactionList(.delegate(delegate)))):
                return transactionListDelegate(delegate, state: &state)

            case let .path(.element(_, .categoryList(.delegate(delegate)))):
                return categoryListDelegate(delegate, state: &state)

            case let .path(.element(id, .categoryForm(.delegate(delegate)))):
                return categoryFormDelegate(delegate, from: id, state: &state)

            case let .path(.element(id, .budgetSettings(.delegate(delegate)))):
                return budgetSettingsDelegate(delegate, from: id, state: &state)

            case let .path(.element(id, .budgetAmountEntry(.delegate(delegate)))):
                return budgetAmountEntryDelegate(delegate, from: id, state: &state)

            case let .transactionSaveTransitionFinished(editor, transaction, isNew):
                return finishTransactionSave(editor: editor, transaction: transaction, isNew: isNew, state: &state)

            case let .budgetSaveTransitionFinished(settings):
                return finishBudgetSave(settings: settings, state: &state)

            case .path, .delegate:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }
}
