import BudgetFeature
import ComposableArchitecture
import Domain
import Foundation
import Testing
import TransactionEditorFeature
import TransactionListFeature
@testable import SolSol

@MainActor
struct AppPathStackTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private var lunch: Domain.Transaction {
        Domain.Transaction(id: UUID(1), type: .expense, amount: 5_000, category: .Default.food, title: "점심", date: now)
    }

    private func stack(_ path: AppPath.State...) -> AppPathStack.State {
        AppPathStack.State(path: StackState(path))
    }

    @Test func newTransactionSaved_reportsEvent_thenPopsToRootAndReturnsSavedTransaction() async {
        let clock = TestClock()
        let store = TestStore(initialState: stack(.transactionEditor(TransactionEditorFeature.State(date: now)))) {
            AppPathStack()
        } withDependencies: {
            $0.continuousClock = clock
        }

        await store.send(\.path[id: 0].transactionEditor.delegate.saved, (lunch, isNew: true))
        await store.receive(\.delegate.event.transactionSaved)
        await clock.advance(by: .milliseconds(650))
        await store.receive(\.transactionSaveTransitionFinished) {
            $0.path = StackState()
        }
        await store.receive(\.delegate.returnedToRoot, lunch)
    }

    @Test func editedTransactionSaved_popsToPreviousScreenOnly() async {
        let clock = TestClock()
        let store = TestStore(initialState: stack(.transactionEditor(TransactionEditorFeature.State(transaction: lunch)))) {
            AppPathStack()
        } withDependencies: {
            $0.continuousClock = clock
        }

        await store.send(\.path[id: 0].transactionEditor.delegate.saved, (lunch, isNew: false))
        await store.receive(\.delegate.event.transactionSaved)
        await clock.advance(by: .milliseconds(650))
        await store.receive(\.transactionSaveTransitionFinished) {
            $0.path = StackState()
        }
    }

    @Test func addFromList_returnsToThatList() async {
        let clock = TestClock()
        let list = TransactionListFeature.State(month: .month(containing: now), today: now)
        let store = TestStore(initialState: stack(.transactionList(list))) {
            AppPathStack()
        } withDependencies: {
            $0.date = .constant(now)
            $0.continuousClock = clock
        }

        await store.send(\.path[id: 0].transactionList.delegate.addTransaction) {
            $0.path[id: 1] = .transactionEditor(TransactionEditorFeature.State(date: self.now))
        }
        await store.send(\.path[id: 1].transactionEditor.delegate.saved, (lunch, isNew: true))
        await store.receive(\.delegate.event.transactionSaved)
        await clock.advance(by: .milliseconds(650))
        await store.receive(\.transactionSaveTransitionFinished) {
            $0.path[id: 1] = nil
        }
    }

    @Test func saveTransition_afterUserLeftEditor_doesNothing() async {
        let clock = TestClock()
        let store = TestStore(initialState: stack(.transactionEditor(TransactionEditorFeature.State(date: now)))) {
            AppPathStack()
        } withDependencies: {
            $0.continuousClock = clock
        }

        await store.send(\.path[id: 0].transactionEditor.delegate.saved, (lunch, isNew: true))
        await store.receive(\.delegate.event.transactionSaved)
        await store.send(.path(.popFrom(id: 0))) { $0.path = StackState() }
        await clock.advance(by: .milliseconds(650))
        await store.receive(\.transactionSaveTransitionFinished)
    }

    @Test func listDelegates_pushEditorAndBudgetSettings() async {
        let list = TransactionListFeature.State(month: .month(containing: now), today: now)
        let store = TestStore(initialState: stack(.transactionList(list))) {
            AppPathStack()
        } withDependencies: {
            $0.date = .constant(now)
        }

        await store.send(\.path[id: 0].transactionList.delegate.editTransaction, lunch) {
            $0.path[id: 1] = .transactionEditor(TransactionEditorFeature.State(transaction: self.lunch))
        }
        await store.send(\.path[id: 0].transactionList.delegate.openBudgetSettings) {
            $0.path[id: 2] = .budgetSettings(BudgetSettingsFeature.State(today: self.now))
        }
    }

    @Test func budgetSaved_reportsEvent_thenReturnsToPreviousScreen() async {
        let clock = TestClock()
        let list = TransactionListFeature.State(month: .month(containing: now), today: now)
        let store = TestStore(initialState: stack(.transactionList(list), .budgetSettings(BudgetSettingsFeature.State(today: now)))) {
            AppPathStack()
        } withDependencies: {
            $0.continuousClock = clock
        }

        await store.send(\.path[id: 1].budgetSettings.delegate.saved)
        await store.receive(\.delegate.event.budgetSaved)
        await clock.advance(by: .milliseconds(650))
        await store.receive(\.budgetSaveTransitionFinished) {
            $0.path[id: 1] = nil
        }
    }
}
