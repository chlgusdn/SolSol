import BudgetFeature
import ComposableArchitecture
import SwiftUI

struct BudgetTabCoordinatorView: View {
    let store: StoreOf<BudgetTabCoordinator>

    var body: some View {
        AppPathNavigationStack(store: store.scope(state: \.stack, action: \.stack)) {
            BudgetStatusView(store: store.scope(state: \.root, action: \.root))
        }
    }
}

#Preview {
    BudgetTabCoordinatorView(store: Store(initialState: BudgetTabCoordinator.State(today: .now)) {
        BudgetTabCoordinator()
    })
}
