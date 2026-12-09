import BudgetFeature
import CategoryFeature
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

    @Test func editorDiscardConfirmed_popsOnlyTheEditor() async {
        let store = TestStore(initialState: stack(
            .transactionDetail(TransactionDetailFeature.State(transaction: lunch)),
            .transactionEditor(TransactionEditorFeature.State(transaction: lunch))
        )) {
            AppPathStack()
        }

        await store.send(\.path[id: 1].transactionEditor.binding.title, "저녁") {
            $0.path[id: 1, case: \.transactionEditor]?.title = "저녁"
        }
        await store.send(\.path[id: 1].transactionEditor.backButtonTapped) {
            $0.path[id: 1, case: \.transactionEditor]?.alert = .discardChanges
        }
        await store.send(\.path[id: 1].transactionEditor.alert.confirmDiscard) {
            $0.path[id: 1, case: \.transactionEditor]?.alert = nil
        }
        await store.receive(\.path.popFrom) {
            $0.path.pop(from: 1)
        }
        #expect(store.state.path.count == 1)
    }

    @Test func budgetAmount_pushesEntry_thenConfirmReturnsToSettingsWithAmount() async {
        var settings = BudgetSettingsFeature.State(today: now)
        settings.hasLoaded = true
        let store = TestStore(initialState: stack(.budgetSettings(settings))) {
            AppPathStack()
        }

        await store.send(\.path[id: 0].budgetSettings.amountRowTapped, .budget)
        await store.receive(\.path[id: 0].budgetSettings.delegate.enterAmount) {
            $0.path[id: 1] = .budgetAmountEntry(AmountEntryFeature.State(field: .budget, amount: 0))
        }
        await store.send(\.path[id: 1].budgetAmountEntry.keypadTapped, .digit(5)) {
            $0.path[id: 1, case: \.budgetAmountEntry]?.amount = 5
        }
        await store.send(\.path[id: 1].budgetAmountEntry.confirmButtonTapped)
        await store.receive(\.path[id: 1].budgetAmountEntry.delegate.confirmed) {
            $0.path.pop(from: 1)
        }
        await store.receive(\.path[id: 0].budgetSettings.amountEntered) {
            $0.path[id: 0, case: \.budgetSettings]?.draft = settings.draft.withAmount(5)
        }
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

    @Test func listDelegates_pushDetailAndBudgetSettings() async {
        let list = TransactionListFeature.State(month: .month(containing: now), today: now)
        let store = TestStore(initialState: stack(.transactionList(list))) {
            AppPathStack()
        } withDependencies: {
            $0.date = .constant(now)
        }

        await store.send(\.path[id: 0].transactionList.delegate.showTransaction, lunch) {
            $0.path[id: 1] = .transactionDetail(TransactionDetailFeature.State(transaction: self.lunch))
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

    // MARK: - 거래 상세

    @Test func detailEdit_savesThenReturnsToDetailWithUpdatedContent() async {
        let clock = TestClock()
        let store = TestStore(initialState: stack(.transactionDetail(TransactionDetailFeature.State(transaction: lunch)))) {
            AppPathStack()
        } withDependencies: {
            $0.continuousClock = clock
        }

        await store.send(\.path[id: 0].transactionDetail.editButtonTapped)
        await store.receive(\.path[id: 0].transactionDetail.delegate.edit) {
            $0.path[id: 1] = .transactionEditor(TransactionEditorFeature.State(transaction: self.lunch))
        }
        var edited = lunch
        edited.amount = 7_000
        await store.send(\.path[id: 1].transactionEditor.delegate.saved, (edited, isNew: false))
        await store.receive(\.delegate.event.transactionSaved)
        await clock.advance(by: .milliseconds(650))
        await store.receive(\.transactionSaveTransitionFinished) {
            $0.path[id: 1] = nil
        }
        await store.receive(\.path[id: 0].transactionDetail.transactionUpdated) {
            $0.path[id: 0]?.modify(\.transactionDetail) { $0.transaction = edited }
        }
    }

    @Test func detailDelete_popsDetail() async {
        let list = TransactionListFeature.State(month: .month(containing: now), today: now)
        let store = TestStore(
            initialState: stack(.transactionList(list), .transactionDetail(TransactionDetailFeature.State(transaction: lunch)))
        ) {
            AppPathStack()
        }

        await store.send(\.path[id: 1].transactionDetail.delegate.deleted, lunch) {
            $0.path[id: 1] = nil
        }
    }

    // MARK: - 카테고리

    @Test func editorAddCategory_pushesForm_thenSaveReturnsAndSelectsNewCategory() async {
        let delivery = TransactionCategory(id: UUID(5), type: .expense, name: "배달", colorKey: "purple", iconKey: "food", sortOrder: 0)
        let store = TestStore(initialState: stack(.transactionEditor(TransactionEditorFeature.State(date: now)))) {
            AppPathStack()
        }

        await store.send(\.path[id: 0].transactionEditor.addCategoryButtonTapped)
        await store.receive(\.path[id: 0].transactionEditor.delegate.addCategory) {
            $0.path[id: 1] = .categoryForm(CategoryFormFeature.State())
        }
        await store.send(\.path[id: 1].categoryForm.delegate.saved, (delivery, isNew: true)) {
            $0.path[id: 1] = nil
        }
        await store.receive(\.path[id: 0].transactionEditor.categoryAdded) {
            $0.path[id: 0]?.modify(\.transactionEditor) {
                $0.expenseCategories.append(delivery)
                $0.categoryID = delivery.id
            }
        }
    }

    @Test func categoryDeleted_popsFormBackToList() async {
        let custom = TransactionCategory(id: UUID(9), type: .expense, name: "배달", colorKey: "orange", sortOrder: 7)
        let store = TestStore(initialState: stack(
            .categoryList(CategoryListFeature.State()),
            .categoryForm(CategoryFormFeature.State(mode: .edit(custom)))
        )) {
            AppPathStack()
        }

        await store.send(\.path[id: 1].categoryForm.delegate.deleted, custom) {
            $0.path.pop(from: 1)
        }
    }

    @Test func categoryList_pushesAddAndEditForms_andSaveReturnsToList() async {
        let cafe = TransactionCategory.Default.cafe
        let store = TestStore(initialState: stack(.categoryList(CategoryListFeature.State()))) {
            AppPathStack()
        }

        await store.send(\.path[id: 0].categoryList.delegate.add) {
            $0.path[id: 1] = .categoryForm(CategoryFormFeature.State())
        }
        await store.send(.path(.popFrom(id: 1))) { $0.path[id: 1] = nil }
        await store.send(\.path[id: 0].categoryList.delegate.edit, cafe) {
            $0.path[id: 2] = .categoryForm(CategoryFormFeature.State(mode: .edit(cafe)))
        }
        var renamed = cafe
        renamed.name = "커피"
        await store.send(\.path[id: 2].categoryForm.delegate.saved, (renamed, isNew: false)) {
            $0.path[id: 2] = nil
        }
    }
}
