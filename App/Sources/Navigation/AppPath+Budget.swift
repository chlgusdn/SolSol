import BudgetFeature
import ComposableArchitecture
import DesignSystem
import Foundation

/// 예산 화면의 이동 규칙
extension AppPathStack {
    func budgetSettingsDelegate(
        _ delegate: BudgetSettingsFeature.Action.Delegate,
        from id: StackElementID,
        state: inout State
    ) -> Effect<Action> {
        switch delegate {
        case .saved:
            return .merge(
                .send(.delegate(.event(.budgetSaved))),
                .run { [clock] send in
                    try await clock.sleep(for: SDDuration.saveToNavigate)
                    await send(.budgetSaveTransitionFinished(settings: id))
                }
            )

        case let .enterAmount(field, amount):
            state.path.append(.budgetAmountEntry(AmountEntryFeature.State(field: field, amount: amount)))
            return .none
        }
    }

    /// 확인하면 예산 설정으로 돌아가 금액을 넣는다
    func budgetAmountEntryDelegate(
        _ delegate: AmountEntryFeature.Action.Delegate,
        from id: StackElementID,
        state: inout State
    ) -> Effect<Action> {
        switch delegate {
        case let .confirmed(field, amount):
            guard state.path.ids.contains(id) else { return .none }
            state.path.pop(from: id)
            guard let settingsID = state.path.ids.last, case .budgetSettings = state.path[id: settingsID] else {
                return .none
            }
            return .send(.path(.element(id: settingsID, action: .budgetSettings(.amountEntered(field, amount)))))
        }
    }

    /// 예산 탭에서 왔으면 텅장방지로, 지출 리스트에서 왔으면 그 리스트로 돌아간다
    func finishBudgetSave(settings id: StackElementID, state: inout State) -> Effect<Action> {
        guard state.path.ids.contains(id) else { return .none }
        state.path.pop(from: id)
        return .none
    }
}
