import ComposableArchitecture
import Domain
import Foundation
import HomeFeature
import Testing
import TransactionEditorFeature
import TransactionListFeature
@testable import SolSol

@MainActor
struct HomeTabCoordinatorTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let calendar = Calendar.current

    @Test func addFromHome_pushesEditorOnSelectedDay_thenSaveReturnsHomeOnSavedDay() async {
        let clock = TestClock()
        let selectedDay = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -2, to: now)!)
        var initialState = HomeTabCoordinator.State(today: now)
        initialState.root.selectedDay = selectedDay
        let store = TestStore(initialState: initialState) {
            HomeTabCoordinator()
        } withDependencies: {
            $0.date = .constant(now)
            $0.uuid = .incrementing
            $0.continuousClock = clock
            $0.transactionClient.save = { _ in }
        }

        let recordedAt = selectedDay.settingTime(from: now)
        await store.send(\.root.addButtonTapped)
        await store.receive(\.root.delegate.addTransaction) {
            $0.stack.path[id: 0] = .transactionEditor(TransactionEditorFeature.State(date: recordedAt))
        }
        await store.send(\.stack.path[id: 0].transactionEditor.keypadTapped, .digit(5)) {
            $0.stack.path[id: 0]?.modify(\.transactionEditor) { $0.amount = 5 }
        }
        await store.send(\.stack.path[id: 0].transactionEditor.saveButtonTapped) {
            $0.stack.path[id: 0]?.modify(\.transactionEditor) { $0.isSaving = true }
        }
        await store.receive(\.stack.path[id: 0].transactionEditor.saveFinished) {
            $0.stack.path[id: 0]?.modify(\.transactionEditor) { $0.isSaved = true }
        }
        await store.receive(\.stack.path[id: 0].transactionEditor.delegate.saved)
        await store.receive(\.stack.delegate.event.transactionSaved)
        await store.receive(\.delegate.transactionSaved)

        // 홈에서 다른 날을 보고 있어도 저장한 날로 돌아온다
        await store.send(\.root.dayTapped, now) { $0.root.selectedDay = self.calendar.startOfDay(for: self.now) }
        await clock.advance(by: .milliseconds(650))
        await store.receive(\.stack.transactionSaveTransitionFinished) {
            $0.stack.path = StackState()
        }
        await store.receive(\.stack.delegate.returnedToRoot)
        await store.receive(\.root.transactionSaved) {
            $0.root.selectedDay = selectedDay
        }
    }

    @Test func saveDatedInAnotherMonth_returnsHomeOnThatMonthAndDay() async {
        let clock = TestClock()
        let lastMonth = DateInterval.month(containing: now).shiftedMonth(by: -1)
        let savedDay = calendar.date(byAdding: .day, value: 9, to: lastMonth.start)!
        let store = TestStore(initialState: HomeTabCoordinator.State(today: now)) {
            HomeTabCoordinator()
        } withDependencies: {
            $0.date = .constant(now)
            $0.uuid = .incrementing
            $0.continuousClock = clock
            $0.transactionClient.save = { _ in }
            $0.transactionClient.observe = { _ in .finished() }
        }
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(\.root.addButtonTapped)
        await store.receive(\.root.delegate.addTransaction)
        await store.send(\.stack.path[id: 0].transactionEditor.keypadTapped, .digit(5))
        await store.send(\.stack.path[id: 0].transactionEditor.dateSelected, savedDay)
        await store.send(\.stack.path[id: 0].transactionEditor.saveButtonTapped)
        await store.receive(\.stack.path[id: 0].transactionEditor.delegate.saved)
        await clock.advance(by: .milliseconds(650))
        await store.receive(\.stack.delegate.returnedToRoot)
        await store.receive(\.root.transactionSaved) {
            $0.root.month = lastMonth
            $0.root.selectedDay = self.calendar.startOfDay(for: savedDay)
        }
        #expect(store.state.stack.path.isEmpty)
    }

    @Test func editTransaction_pushesEditor() async {
        let transaction = Domain.Transaction(id: UUID(1), type: .expense, amount: 5_000, category: .Default.food, title: "점심", date: now)
        let store = TestStore(initialState: HomeTabCoordinator.State(today: now)) {
            HomeTabCoordinator()
        }

        await store.send(\.root.transactionTapped, transaction)
        await store.receive(\.root.delegate.editTransaction) {
            $0.stack.path[id: 0] = .transactionEditor(TransactionEditorFeature.State(transaction: transaction))
        }
    }

    @Test func viewAll_pushesTransactionListForHomeMonth() async {
        var initialState = HomeTabCoordinator.State(today: now)
        initialState.root.month = initialState.root.month.shiftedMonth(by: -1)
        let store = TestStore(initialState: initialState) {
            HomeTabCoordinator()
        } withDependencies: {
            $0.date = .constant(now)
        }

        await store.send(\.root.shortcutTapped, .transactionList)
        await store.receive(\.root.delegate.open) {
            $0.stack.path[id: 0] = .transactionList(TransactionListFeature.State(month: initialState.root.month, today: self.now))
        }
    }

    @Test func fixedExpense_pushesComingSoonScreen() async {
        let store = TestStore(initialState: HomeTabCoordinator.State(today: now)) {
            HomeTabCoordinator()
        }

        await store.send(\.root.shortcutTapped, .fixedExpense)
        await store.receive(\.root.delegate.open) {
            $0.stack.path[id: 0] = .comingSoon(ComingSoonFeature.State(title: "고정 지출"))
        }
    }
}
