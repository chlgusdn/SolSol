import ComposableArchitecture
import SettingsFeature
import SwiftUI

struct SettingsTabCoordinatorView: View {
    let store: StoreOf<SettingsTabCoordinator>

    var body: some View {
        AppPathNavigationStack(store: store.scope(state: \.stack, action: \.stack)) {
            SettingsView(store: store.scope(state: \.root, action: \.root))
        }
    }
}

#Preview {
    SettingsTabCoordinatorView(store: Store(initialState: SettingsTabCoordinator.State()) {
        SettingsTabCoordinator()
    })
}
