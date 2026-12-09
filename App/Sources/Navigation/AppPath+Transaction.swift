import BudgetFeature
import CategoryFeature
import ComposableArchitecture
import DesignSystem
import Domain
import Foundation
import TransactionEditorFeature
import TransactionListFeature

/// 거래 화면(입력·상세·목록)의 이동 규칙
extension AppPathStack {
    func transactionEditorDelegate(
        _ delegate: TransactionEditorFeature.Action.Delegate,
        from id: StackElementID,
        state: inout State
    ) -> Effect<Action> {
        switch delegate {
        case let .saved(transaction, isNew):
            // 기획서: 토스트를 보여준 뒤 잠시 후 화면을 옮긴다
            return .merge(
                .send(.delegate(.event(.transactionSaved(transaction, isNew: isNew)))),
                .run { [clock] send in
                    try await clock.sleep(for: SDDuration.saveToNavigate)
                    await send(.transactionSaveTransitionFinished(editor: id, transaction: transaction, isNew: isNew))
                }
            )

        case .addCategory:
            state.path.append(.categoryForm(CategoryFormFeature.State()))
            return .none
        }
    }

    func transactionDetailDelegate(
        _ delegate: TransactionDetailFeature.Action.Delegate,
        from id: StackElementID,
        state: inout State
    ) -> Effect<Action> {
        switch delegate {
        case let .edit(transaction):
            state.path.append(.transactionEditor(TransactionEditorFeature.State(transaction: transaction)))
        case .deleted:
            state.path.pop(from: id)
        }
        return .none
    }

    func transactionListDelegate(
        _ delegate: TransactionListFeature.Action.Delegate,
        state: inout State
    ) -> Effect<Action> {
        switch delegate {
        case .addTransaction:
            state.path.append(.transactionEditor(TransactionEditorFeature.State(date: now)))
        case let .showTransaction(transaction):
            state.path.append(.transactionDetail(TransactionDetailFeature.State(transaction: transaction)))
        case .openBudgetSettings:
            state.path.append(.budgetSettings(BudgetSettingsFeature.State(today: now)))
        }
        return .none
    }

    /// 저장 후에는 입력 화면을 들어온 화면으로 돌아간다 (홈·지출 리스트·예산 어디서 왔든)
    func finishTransactionSave(
        editor id: StackElementID,
        transaction: Domain.Transaction,
        isNew: Bool,
        state: inout State
    ) -> Effect<Action> {
        // 기다리는 사이 사용자가 직접 뒤로 갔으면 아무것도 하지 않는다
        guard state.path.ids.contains(id) else { return .none }
        state.path.pop(from: id)
        // 상세에서 수정했으면 상세가 바뀐 내용을 보여준다
        if let detailID = state.path.ids.last, case .transactionDetail = state.path[id: detailID] {
            return .send(.path(.element(id: detailID, action: .transactionDetail(.transactionUpdated(transaction)))))
        }
        guard isNew, state.path.isEmpty else { return .none }
        return .send(.delegate(.returnedToRoot(afterSaving: transaction)))
    }
}
