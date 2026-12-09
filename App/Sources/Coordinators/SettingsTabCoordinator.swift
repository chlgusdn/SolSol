import CategoryFeature
import ComposableArchitecture
import Foundation
import SettingsFeature

/// [설정] 탭 — 설정 루트 → 카테고리 관리·추가·편집 push
@Reducer
struct SettingsTabCoordinator {
    @ObservableState
    struct State: Equatable {
        var root: SettingsFeature.State
        var stack = AppPathStack.State()

        init(appVersion: String = "1.0.0") {
            self.root = SettingsFeature.State(appVersion: appVersion)
        }
    }

    enum Action {
        case root(SettingsFeature.Action)
        case stack(AppPathStack.Action)
        case delegate(TabEvent)
    }

    var body: some ReducerOf<Self> {
        Scope(state: \.root, action: \.root) {
            SettingsFeature()
        }
        Scope(state: \.stack, action: \.stack) {
            AppPathStack()
        }
        Reduce { state, action in
            switch action {
            case .root(.delegate(.openCategoryManagement)):
                state.stack.path.append(.categoryList(CategoryListFeature.State()))
                return .none

            case .root(.delegate(.dataReset)):
                return .send(.delegate(.dataReset))

            case let .stack(.delegate(.event(event))):
                return .send(.delegate(event))

            case .root, .stack, .delegate:
                return .none
            }
        }
    }
}
