import CategoryFeature
import ComposableArchitecture
import Foundation

/// 카테고리 화면(관리 목록·추가·편집)의 이동 규칙
extension AppPathStack {
    func categoryListDelegate(
        _ delegate: CategoryListFeature.Action.Delegate,
        state: inout State
    ) -> Effect<Action> {
        switch delegate {
        case .add:
            state.path.append(.categoryForm(CategoryFormFeature.State()))
        case let .edit(category):
            state.path.append(.categoryForm(CategoryFormFeature.State(mode: .edit(category))))
        }
        return .none
    }

    /// 저장하면 들어온 화면으로 돌아간다. 거래 입력에서 왔으면 새 카테고리를 골라 둔다
    func categoryFormDelegate(
        _ delegate: CategoryFormFeature.Action.Delegate,
        from id: StackElementID,
        state: inout State
    ) -> Effect<Action> {
        switch delegate {
        case let .saved(category, isNew):
            guard state.path.ids.contains(id) else { return .none }
            state.path.pop(from: id)
            guard isNew, let editorID = state.path.ids.last, case .transactionEditor = state.path[id: editorID] else {
                return .none
            }
            return .send(.path(.element(id: editorID, action: .transactionEditor(.categoryAdded(category)))))

        case .deleted:
            guard state.path.ids.contains(id) else { return .none }
            state.path.pop(from: id)
            return .none
        }
    }
}
