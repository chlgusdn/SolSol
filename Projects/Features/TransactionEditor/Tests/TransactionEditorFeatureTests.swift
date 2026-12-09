import Clients
import ComposableArchitecture
import Domain
import Foundation
import Testing
@testable import TransactionEditorFeature

@MainActor
struct TransactionEditorFeatureTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func keypad_buildsAmount_andSaveCreatesExpense() async {
        let saved = LockIsolated<Domain.Transaction?>(nil)
        let store = TestStore(initialState: TransactionEditorFeature.State(date: now)) {
            TransactionEditorFeature()
        } withDependencies: {
            $0.uuid = .incrementing
            $0.transactionClient.save = { transaction in saved.setValue(transaction) }
        }

        #expect(!store.state.canSave)
        await store.send(.keypadTapped(.digit(4))) { $0.amount = 4 }
        await store.send(.keypadTapped(.digit(5))) { $0.amount = 45 }
        await store.send(.keypadTapped(.doubleZero)) { $0.amount = 4_500 }
        await store.send(.categoryTapped(TransactionCategory.Default.cafe.id)) {
            $0.categoryID = TransactionCategory.Default.cafe.id
        }
        await store.send(\.binding.title, " 아메리카노 ") { $0.title = " 아메리카노 " }
        await store.send(.fixedToggled) { $0.isFixed = true }
        await store.send(.saveButtonTapped) { $0.isSaving = true }

        let expected = Domain.Transaction(
            id: UUID(0), type: .expense, amount: 4_500, category: .Default.cafe,
            title: "아메리카노", date: now, isFixed: true
        )
        await store.receive(\.saveFinished) { $0.isSaved = true }
        await store.receive(.delegate(.saved(expected, isNew: true)))
        #expect(saved.value == expected)
    }

    @Test func overLimit_shakesAndShowsToast_keepingAmount() async {
        var state = TransactionEditorFeature.State(date: now)
        state.amount = 1_000_000_000
        let store = TestStore(initialState: state) { TransactionEditorFeature() }

        await store.send(.keypadTapped(.digit(1))) {
            $0.shakeCount = 1
            $0.toast = "최대 9,999,999,999원까지 입력할 수 있어요"
        }
        await store.send(.keypadTapped(.delete)) { $0.amount = 100_000_000 }
    }

    @Test func income_isNeverFixed_andUsesIncomeCategory_withDefaultTitle() async {
        let saved = LockIsolated<Domain.Transaction?>(nil)
        var state = TransactionEditorFeature.State(date: now)
        state.amount = 3_000_000
        state.isFixed = true
        let store = TestStore(initialState: state) {
            TransactionEditorFeature()
        } withDependencies: {
            $0.uuid = .incrementing
            $0.transactionClient.save = { transaction in saved.setValue(transaction) }
        }

        await store.send(.typeChanged(.income)) {
            $0.type = .income
            $0.isFixed = false
            $0.categoryID = TransactionCategory.Default.income.id
        }
        await store.send(.saveButtonTapped) { $0.isSaving = true }
        await store.receive(\.saveFinished) { $0.isSaved = true }
        await store.receive(\.delegate.saved)

        #expect(saved.value?.type == .income)
        #expect(saved.value?.category == .Default.income)
        #expect(saved.value?.title == "수익")
        #expect(saved.value?.isFixed == false)
    }

    @Test func edit_keepsId_andReportsNotNew() async {
        let original = Domain.Transaction(id: UUID(7), type: .expense, amount: 5_000, category: .Default.food, title: "점심", date: now)
        let store = TestStore(initialState: TransactionEditorFeature.State(transaction: original)) {
            TransactionEditorFeature()
        } withDependencies: {
            $0.transactionClient.save = { _ in }
        }

        await store.send(.keypadTapped(.delete)) { $0.amount = 500 }
        await store.send(.saveButtonTapped) { $0.isSaving = true }
        var edited = original
        edited.amount = 500
        await store.receive(\.saveFinished) { $0.isSaved = true }
        await store.receive(.delegate(.saved(edited, isNew: false)))
    }

    @Test func save_afterSaved_isIgnored() async {
        var state = TransactionEditorFeature.State(date: now)
        state.amount = 1_000
        state.isSaving = true
        state.isSaved = true
        let store = TestStore(initialState: state) { TransactionEditorFeature() }

        await store.send(.saveButtonTapped)
    }

    @Test func dateSelected_changesDayButKeepsTime() async {
        let calendar = Calendar.current
        let store = TestStore(initialState: TransactionEditorFeature.State(date: now)) { TransactionEditorFeature() }
        let threeDaysAgo = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -3, to: now)!)

        await store.send(.dateRowTapped) { $0.panel = .calendar }
        // 날짜를 고르면 달력이 접힌다
        await store.send(.dateSelected(threeDaysAgo)) {
            $0.date = calendar.date(byAdding: .day, value: -3, to: self.now)!
            $0.panel = nil
        }
    }

    @Test func uncategorized_isHiddenFromChips_unlessEditingSuchTransaction_thenDisappearsWhenChanged() async {
        let delivery = TransactionCategory(id: UUID(9), type: .expense, name: "배달", colorKey: "orange", sortOrder: 7)
        let all = TransactionCategory.Default.all + [delivery, TransactionCategory.Default.uncategorized]
        let create = TestStore(initialState: TransactionEditorFeature.State(date: now)) { TransactionEditorFeature() }
        await create.send(.categoriesLoaded(all)) {
            $0.expenseCategories = TransactionCategory.Default.expenses + [delivery]
        }

        let orphan = Transaction(id: UUID(7), type: .expense, amount: 20_000, category: .Default.uncategorized, title: "치킨", date: now)
        let edit = TestStore(initialState: TransactionEditorFeature.State(transaction: orphan)) { TransactionEditorFeature() }
        await edit.send(.categoriesLoaded(all)) {
            $0.expenseCategories = TransactionCategory.Default.expenses + [delivery, .Default.uncategorized]
        }
        #expect(edit.state.selectedCategory == .Default.uncategorized)
        await edit.send(.categoryTapped(TransactionCategory.Default.food.id)) {
            $0.categoryID = TransactionCategory.Default.food.id
            $0.expenseCategories = TransactionCategory.Default.expenses + [delivery]
        }
    }

    @Test func panels_newStartsWithKeypad_editStartsClosed() {
        #expect(TransactionEditorFeature.State(date: now).panel == .keypad)
        #expect(TransactionEditorFeature.State(transaction: Transaction.previewSamples[0]).panel == nil)
    }

    @Test func keypadCalendarAndKeyboard_areMutuallyExclusive() async {
        let store = TestStore(initialState: TransactionEditorFeature.State(date: now)) { TransactionEditorFeature() }

        // 키패드 → 달력
        await store.send(.dateRowTapped) { $0.panel = .calendar }
        // 달력 → 키보드: 제목 칸에 포커스가 가면 달력이 닫힌다
        await store.send(\.binding.focusedField, .title) {
            $0.focusedField = .title
            $0.panel = nil
        }
        // 키보드 → 달력: 키보드가 내려간다
        await store.send(.dateRowTapped) {
            $0.focusedField = nil
            $0.panel = .calendar
        }
        // 달력 행을 다시 누르면 접힌다
        await store.send(.dateRowTapped) { $0.panel = nil }
        // 키보드 → 금액: 키보드가 내려가고 키패드가 열린다
        await store.send(\.binding.focusedField, .memo) { $0.focusedField = .memo }
        await store.send(.amountTapped) {
            $0.focusedField = nil
            $0.panel = .keypad
        }
        // 키패드 → 키보드
        await store.send(\.binding.focusedField, .title) {
            $0.focusedField = .title
            $0.panel = nil
        }
        await store.send(.backgroundTapped) { $0.focusedField = nil }
    }

    @Test func back_withoutChanges_dismissesRightAway() async {
        let dismissed = LockIsolated(false)
        let store = TestStore(initialState: TransactionEditorFeature.State(transaction: Transaction.previewSamples[0])) {
            TransactionEditorFeature()
        } withDependencies: {
            $0.dismiss = DismissEffect { dismissed.setValue(true) }
        }

        #expect(!store.state.hasChanges)
        await store.send(.backButtonTapped)
        #expect(dismissed.value)
    }

    @Test func back_withChanges_asksToDiscard_cancelKeepsDraft_confirmDismisses() async {
        let dismissed = LockIsolated(false)
        let store = TestStore(initialState: TransactionEditorFeature.State(date: now)) {
            TransactionEditorFeature()
        } withDependencies: {
            $0.dismiss = DismissEffect { dismissed.setValue(true) }
        }

        await store.send(\.binding.title, "점심") { $0.title = "점심" }
        #expect(store.state.hasChanges)
        await store.send(.backButtonTapped) { $0.alert = .discardChanges }
        await store.send(.alert(.dismiss)) { $0.alert = nil }
        #expect(!dismissed.value)
        #expect(store.state.title == "점심")

        // 처음과 같아지면 바뀐 게 없는 것으로 본다
        await store.send(\.binding.title, "") { $0.title = "" }
        #expect(!store.state.hasChanges)
        await store.send(.dateRowTapped) { $0.panel = .calendar }
        #expect(!store.state.hasChanges)

        await store.send(.keypadTapped(.digit(5))) { $0.amount = 5 }
        await store.send(.backButtonTapped) { $0.alert = .discardChanges }
        await store.send(.alert(.presented(.confirmDiscard))) { $0.alert = nil }
        #expect(dismissed.value)
    }

    @Test func saved_noLongerCountsAsChanges() {
        var state = TransactionEditorFeature.State(date: now)
        state.amount = 1_000
        #expect(state.hasChanges)
        state.isSaved = true
        #expect(!state.hasChanges)
    }

    @Test func addCategory_asksAppToPush_thenSelectsAddedCategory() async {
        let store = TestStore(initialState: TransactionEditorFeature.State(date: now)) { TransactionEditorFeature() }

        await store.send(.addCategoryButtonTapped)
        await store.receive(.delegate(.addCategory))

        let added = TransactionCategory(id: UUID(0), type: .expense, name: "반려동물", colorKey: "purple", sortOrder: 7)
        await store.send(.categoryAdded(added)) {
            $0.expenseCategories.append(added)
            $0.categoryID = added.id
        }
        // 화면이 다시 보이며 목록을 먼저 불러왔어도 중복으로 넣지 않는다
        await store.send(.categoryAdded(added))
    }

    @Test func onAppear_loadsExpenseCategoriesFromClient() async {
        let custom = TransactionCategory(id: UUID(9), type: .expense, name: "반려동물", colorKey: "purple", sortOrder: 7)
        let store = TestStore(initialState: TransactionEditorFeature.State(date: now)) {
            TransactionEditorFeature()
        } withDependencies: {
            $0.categoryClient.fetchAll = { TransactionCategory.Default.all + [custom] }
        }

        await store.send(.onAppear)
        await store.receive(\.categoriesLoaded) {
            $0.expenseCategories = TransactionCategory.Default.expenses + [custom]
        }
    }

    @Test func memo_isTruncatedToLimit() async {
        let store = TestStore(initialState: TransactionEditorFeature.State(date: now)) { TransactionEditorFeature() }
        let long = String(repeating: "가", count: Domain.Transaction.memoLimit + 5)

        await store.send(\.binding.memo, long) {
            $0.memo = String(repeating: "가", count: Domain.Transaction.memoLimit)
        }
    }

    @Test func saveFailure_showsAlert_andAllowsRetry() async {
        struct Failure: Error, LocalizedError { var errorDescription: String? { "디스크 오류" } }
        var state = TransactionEditorFeature.State(date: now)
        state.amount = 1_000
        let store = TestStore(initialState: state) {
            TransactionEditorFeature()
        } withDependencies: {
            $0.uuid = .incrementing
            $0.transactionClient.save = { _ in throw Failure() }
        }

        await store.send(.saveButtonTapped) { $0.isSaving = true }
        await store.receive(\.saveFailed) {
            $0.isSaving = false
            $0.alert = AlertState {
                TextState("저장하지 못했어요")
            } message: {
                TextState("디스크 오류")
            }
        }
        #expect(store.state.canSave)
    }
}
