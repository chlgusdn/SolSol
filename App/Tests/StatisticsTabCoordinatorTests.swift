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

    @Test func saveFromStatistics_returnsToStatisticsRoot() async {
        let clock = TestClock()
        let store = TestStore(initialState: StatisticsTabCoordinator.State(today: now)) {
            StatisticsTabCoordinator()
        } withDependencies: {
            $0.date = .constant(now)
            $0.uuid = .incrementing
            $0.continuousClock = clock
            $0.transactionClient.save = { _ in }
        }
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(\.root.addTransactionButtonTapped)
        await store.receive(\.root.delegate.addTransaction)
        await store.send(\.stack.path[id: 0].transactionEditor.keypadTapped, .digit(5))
        await store.send(\.stack.path[id: 0].transactionEditor.saveButtonTapped)
        await store.receive(\.stack.path[id: 0].transactionEditor.delegate.saved)
        await store.receive(\.delegate.transactionSaved)
        await clock.advance(by: .milliseconds(650))
        await store.receive(\.stack.transactionSaveTransitionFinished) {
            $0.stack.path = StackState()
        }
    }
}
