import ComposableArchitecture
import Foundation
import StatisticsFeature
import Testing
import TransactionEditorFeature
@testable import SolSol

@MainActor
struct StatisticsTabCoordinatorTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func emptyStateAdd_pushesEditorForToday() async {
        let store = TestStore(initialState: StatisticsTabCoordinator.State(today: now)) {
            StatisticsTabCoordinator()
        } withDependencies: {
            $0.date = .constant(now)
        }

        await store.send(\.root.addTransactionButtonTapped)
        await store.receive(\.root.delegate.addTransaction) {
            $0.stack.path[id: 0] = .transactionEditor(TransactionEditorFeature.State(date: self.now))
        }
    }
}
