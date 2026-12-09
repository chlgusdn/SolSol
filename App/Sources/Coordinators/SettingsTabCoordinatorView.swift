import ComposableArchitecture
import SwiftUI

struct SettingsTabCoordinatorView: View {
    let store: StoreOf<SettingsTabCoordinator>

    var body: some View {
        AppPathNavigationStack(store: store.scope(state: \.stack, action: \.stack)) {
            ComingSoonView(store: store.scope(state: \.root, action: \.root))
        }
    }
}

#Preview {
    SettingsTabCoordinatorView(store: Store(initialState: SettingsTabCoordinator.State()) {
        SettingsTabCoordinator()
    })
}
