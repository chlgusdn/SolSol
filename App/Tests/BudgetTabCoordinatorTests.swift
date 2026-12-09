import BudgetFeature
import ComposableArchitecture
import Domain
import Foundation
import Testing
import TransactionEditorFeature
@testable import SolSol

@MainActor
struct BudgetTabCoordinatorTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func settings_saveReturnsToBudgetRoot() async {
        let clock = TestClock()
        let store = TestStore(initialState: BudgetTabCoordinator.State(today: now)) {
            BudgetTabCoordinator()
        } withDependencies: {
            $0.date = .constant(now)
            $0.continuousClock = clock
        }

        await store.send(\.root.settingsButtonTapped)
        await store.receive(\.root.delegate.openSettings) {
            $0.stack.path[id: 0] = .budgetSettings(BudgetSettingsFeature.State(today: self.now))
        }
        await store.send(\.stack.path[id: 0].budgetSettings.delegate.saved)
        await store.receive(\.stack.delegate.event.budgetSaved)
        await store.receive(\.delegate.budgetSaved)
        await clock.advance(by: .milliseconds(650))
        await store.receive(\.stack.budgetSaveTransitionFinished) {
            $0.stack.path = StackState()
        }
    }

    @Test func addExpense_pushesEditorForToday_andSaveReturnsToBudgetRoot() async {
        let clock = TestClock()
        let expense = Domain.Transaction(id: UUID(1), type: .expense, amount: 5_000, category: .Default.food, title: "점심", date: now)
        let store = TestStore(initialState: BudgetTabCoordinator.State(today: now)) {
            BudgetTabCoordinator()
        } withDependencies: {
            $0.date = .constant(now)
            $0.continuousClock = clock
        }

        await store.send(\.root.addExpenseButtonTapped)
        await store.receive(\.root.delegate.addExpense) {
            $0.stack.path[id: 0] = .transactionEditor(TransactionEditorFeature.State(date: self.now))
        }
        await store.send(\.stack.path[id: 0].transactionEditor.delegate.saved, (expense, isNew: true))
        await store.receive(\.stack.delegate.event.transactionSaved)
        await store.receive(\.delegate.transactionSaved)
        await clock.advance(by: .milliseconds(650))
        await store.receive(\.stack.transactionSaveTransitionFinished) {
            $0.stack.path = StackState()
        }
        await store.receive(\.stack.delegate.returnedToRoot)
    }
}
