import ComposableArchitecture
import StatisticsFeature
import SwiftUI

struct StatisticsTabCoordinatorView: View {
    let store: StoreOf<StatisticsTabCoordinator>

    var body: some View {
        AppPathNavigationStack(store: store.scope(state: \.stack, action: \.stack)) {
            StatisticsView(store: store.scope(state: \.root, action: \.root))
        }
    }
}

#Preview {
    StatisticsTabCoordinatorView(store: Store(initialState: StatisticsTabCoordinator.State(today: .now)) {
        StatisticsTabCoordinator()
    })
}
