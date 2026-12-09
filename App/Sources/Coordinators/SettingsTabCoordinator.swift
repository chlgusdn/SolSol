import ComposableArchitecture
import Foundation

/// [설정] 탭 — 설정 화면을 만들기 전까지 루트는 준비 중 화면이다
@Reducer
struct SettingsTabCoordinator {
    @ObservableState
    struct State: Equatable {
        var root = ComingSoonFeature.State(title: "설정")
        var stack = AppPathStack.State()
    }

    enum Action {
        case root(ComingSoonFeature.Action)
        case stack(AppPathStack.Action)
        case delegate(TabEvent)
    }

    var body: some ReducerOf<Self> {
        Scope(state: \.root, action: \.root) {
            ComingSoonFeature()
        }
        Scope(state: \.stack, action: \.stack) {
            AppPathStack()
        }
        Reduce { _, action in
            switch action {
            case let .stack(.delegate(.event(event))):
                return .send(.delegate(event))

            case .root, .stack, .delegate:
                return .none
            }
        }
    }
}
