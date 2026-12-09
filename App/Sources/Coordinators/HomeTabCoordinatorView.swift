import ComposableArchitecture
import HomeFeature
import SwiftUI

struct HomeTabCoordinatorView: View {
    let store: StoreOf<HomeTabCoordinator>

    var body: some View {
        AppPathNavigationStack(store: store.scope(state: \.stack, action: \.stack)) {
            HomeView(store: store.scope(state: \.root, action: \.root))
        }
    }
}

#Preview {
    HomeTabCoordinatorView(store: Store(initialState: HomeTabCoordinator.State(today: .now)) {
        HomeTabCoordinator()
    })
}
