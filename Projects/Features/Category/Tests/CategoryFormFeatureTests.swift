import Clients
import ComposableArchitecture
import Domain
import Foundation
import Testing
@testable import CategoryFeature

@MainActor
struct CategoryFormFeatureTests {
    @Test func add_savesNewExpenseCategoryWithIconAndColor() async {
        let added = LockIsolated<TransactionCategory?>(nil)
        let store = TestStore(initialState: CategoryFormFeature.State()) {
            CategoryFormFeature()
        } withDependencies: {
            $0.uuid = .incrementing
            $0.categoryClient.fetchAll = { TransactionCategory.Default.all }
            $0.categoryClient.add = { added.setValue($0) }
        }

        await store.send(.onAppear)
        await store.receive(\.categoriesLoaded) {
            $0.otherNames = Set(TransactionCategory.Default.all.map(\.name))
        }
        #expect(store.state.nameIssue == .empty)
        #expect(!store.state.isNameTouched)
        #expect(!store.state.canSave)
        await store.send(\.binding.name, " 배달 ") {
            $0.name = " 배달 "
            $0.isNameTouched = true
        }
        await store.send(.iconTapped("food")) { $0.iconKey = "food" }
        await store.send(.colorTapped("purple")) { $0.colorKey = "purple" }
        #expect(store.state.previewName == "배달")
        #expect(store.state.canSave)

        await store.send(.saveButtonTapped) { $0.isSaving = true }
        let expected = TransactionCategory(id: UUID(0), type: .expense, name: "배달", colorKey: "purple", iconKey: "food", sortOrder: 0)
        await store.receive(.delegate(.saved(expected, isNew: true)))
        #expect(added.value == expected)
    }

    @Test func nameIssues_blockSaving() async {
        let store = TestStore(initialState: CategoryFormFeature.State()) { CategoryFormFeature() }
        let netflix = TransactionCategory(id: UUID(9), type: .expense, name: "Netflix", colorKey: "orange", sortOrder: 9)
        await store.send(.categoriesLoaded([TransactionCategory.Default.food, TransactionCategory.Default.income, netflix])) {
            $0.otherNames = ["식비", "수입", "Netflix"]
        }

        await store.send(\.binding.name, "식비") {
            $0.name = "식비"
            $0.isNameTouched = true
        }
        #expect(store.state.nameIssue == .duplicate)
        #expect(!store.state.canSave)

        // 대소문자·앞뒤 공백만 다른 이름도 중복이다
        await store.send(\.binding.name, "  nETFLIX ") { $0.name = "  nETFLIX " }
        #expect(store.state.nameIssue == .duplicate)
        #expect(!store.state.canSave)

        await store.send(\.binding.name, "미분류") { $0.name = "미분류" }
        #expect(store.state.nameIssue == .reserved)
        #expect(!store.state.canSave)

        await store.send(\.binding.name, "123456789") { $0.name = "123456789" }
        #expect(store.state.nameIssue == .tooLong)
        #expect(store.state.nameLength == 9)
        #expect(!store.state.canSave)

        await store.send(\.binding.name, "   ") { $0.name = "   " }
        #expect(store.state.nameIssue == .empty)
        #expect(!store.state.canSave)

        await store.send(.saveButtonTapped)
    }

    /// 조합형(NFD)으로 들어온 이름도 완성형(NFC)의 같은 이름과 같은 이름으로 본다
    @Test func nameIssues_nfdNameMatchesNfcName() async {
        let store = TestStore(initialState: CategoryFormFeature.State()) { CategoryFormFeature() }
        await store.send(.categoriesLoaded([TransactionCategory.Default.cafe])) {
            $0.otherNames = ["카페"]
        }

        let nfdCafe = "카페".decomposedStringWithCanonicalMapping
        #expect(nfdCafe.unicodeScalars.count == 4)
        await store.send(\.binding.name, nfdCafe) {
            $0.name = nfdCafe
            $0.isNameTouched = true
        }
        #expect(store.state.nameIssue == .duplicate)
        #expect(!store.state.canSave)

        let nfdUncategorized = "미분류".decomposedStringWithCanonicalMapping
        #expect(nfdUncategorized.unicodeScalars.count == 7)
        await store.send(\.binding.name, nfdUncategorized) { $0.name = nfdUncategorized }
        #expect(store.state.nameIssue == .reserved)
        #expect(!store.state.canSave)
    }

    /// 카운터·저장 판정은 DB CHECK(length(name) BETWEEN 1 AND 8)와 같은 유니코드 스칼라 수로 센다.
    /// 같은 문자열을 DB가 받는지는 CategoryDAOTests.add_scalarCountMatchesFormCounter에서 고정한다
    @Test func nameCounter_countsUnicodeScalarsLikeDatabase() {
        var state = CategoryFormFeature.State()
        let cases: [(name: String, scalars: Int, canSave: Bool)] = [
            ("🇰🇷", 2, true),
            ("🇰🇷🇰🇷🇰🇷🇰🇷", 8, true),
            ("🇰🇷🇰🇷🇰🇷🇰🇷🇰🇷", 10, false),
            ("👨‍👩‍👧", 5, true),
            ("👨‍👩‍👧가나다", 8, true),
            ("👨‍👩‍👧가나다라", 9, false),
            // 분해된 한글(NFD): "가" = ᄀ + ᅡ 스칼라 2개
            ("\u{1100}\u{1161}", 2, true),
            (String(repeating: "\u{1100}\u{1161}", count: 4), 8, true),
            (String(repeating: "\u{1100}\u{1161}", count: 5), 10, false),
            // 피부색 이모지: 👍🏽 = 👍 + 🏽 스칼라 2개
            ("👍🏽", 2, true),
            ("👍🏽👍🏽👍🏽👍🏽", 8, true),
            ("👍🏽👍🏽👍🏽👍🏽가", 9, false),
            // 앞뒤 공백은 세지 않는다
            ("  가나다라마바사아  ", 8, true),
            (" 가나다라마바사아자 ", 9, false)
        ]
        for (name, scalars, canSave) in cases {
            state.name = name
            #expect(state.nameLength == scalars, "\(name)")
            #expect(state.canSave == canSave, "\(name)")
            #expect((state.nameIssue == .tooLong) == !canSave, "\(name)")
        }
    }

    @Test func edit_unchanged_cannotSave_thenUpdatesKeepingIdentity() async {
        let updated = LockIsolated<TransactionCategory?>(nil)
        let cafe = TransactionCategory.Default.cafe
        let store = TestStore(initialState: CategoryFormFeature.State(mode: .edit(cafe))) {
            CategoryFormFeature()
        } withDependencies: {
            $0.categoryClient.fetchAll = { TransactionCategory.Default.all }
            $0.categoryClient.update = { updated.setValue($0) }
        }

        await store.send(.onAppear)
        // 자기 이름은 중복으로 보지 않는다
        await store.receive(\.categoriesLoaded) {
            $0.otherNames = Set(TransactionCategory.Default.all.filter { $0.id != cafe.id }.map(\.name))
        }
        #expect(store.state.nameIssue == nil)
        #expect(!store.state.canSave)

        await store.send(.colorTapped("blue")) { $0.colorKey = "blue" }
        #expect(store.state.canSave)
        await store.send(.saveButtonTapped) { $0.isSaving = true }

        var expected = cafe
        expected.colorKey = "blue"
        await store.receive(.delegate(.saved(expected, isNew: false)))
        #expect(updated.value == expected)
        #expect(updated.value?.isDefault == true)
    }

    @Test func saveFailure_showsMessageAndAllowsRetry() async {
        struct Failure: Error, LocalizedError { var errorDescription: String? { "디스크가 가득 찼어요" } }
        let store = TestStore(initialState: CategoryFormFeature.State()) {
            CategoryFormFeature()
        } withDependencies: {
            $0.uuid = .incrementing
            $0.categoryClient.add = { _ in throw Failure() }
        }

        await store.send(\.binding.name, "배달") {
            $0.name = "배달"
            $0.isNameTouched = true
        }
        await store.send(.saveButtonTapped) { $0.isSaving = true }
        await store.receive(\.saveFailed) {
            $0.isSaving = false
            $0.errorMessage = "디스크가 가득 찼어요"
        }
        #expect(store.state.canSave)
        await store.send(\.binding.name, "배달음식") {
            $0.name = "배달음식"
            $0.errorMessage = nil
        }
    }

    @Test func back_withoutChanges_dismissesRightAway() async {
        let dismissed = LockIsolated(false)
        let store = TestStore(initialState: CategoryFormFeature.State(mode: .edit(TransactionCategory.Default.cafe))) {
            CategoryFormFeature()
        } withDependencies: {
            $0.dismiss = DismissEffect { dismissed.setValue(true) }
        }

        await store.send(.backButtonTapped)
        #expect(dismissed.value)
    }

    @Test func back_withChanges_asksToDiscard_cancelKeepsEdits_confirmDismisses() async {
        let dismissed = LockIsolated(false)
        let store = TestStore(initialState: CategoryFormFeature.State(mode: .edit(TransactionCategory.Default.cafe))) {
            CategoryFormFeature()
        } withDependencies: {
            $0.dismiss = DismissEffect { dismissed.setValue(true) }
        }

        await store.send(.colorTapped("blue")) { $0.colorKey = "blue" }
        await store.send(.backButtonTapped) { $0.alert = .discardChanges }
        await store.send(.alert(.dismiss)) { $0.alert = nil }
        #expect(!dismissed.value)
        #expect(store.state.colorKey == "blue")

        await store.send(.backButtonTapped) { $0.alert = .discardChanges }
        await store.send(.alert(.presented(.confirmDiscard))) { $0.alert = nil }
        #expect(dismissed.value)
    }

    @Test func add_emptyName_changedIconOrColor_asksToDiscard_revertedDismisses() async {
        let dismissed = LockIsolated(false)
        let store = TestStore(initialState: CategoryFormFeature.State(defaultColorKey: "orange")) {
            CategoryFormFeature()
        } withDependencies: {
            $0.dismiss = DismissEffect { dismissed.setValue(true) }
        }

        // 이름은 비운 채 색만 바꿔도 작성 중인 내용이다
        await store.send(.colorTapped("blue")) { $0.colorKey = "blue" }
        #expect(store.state.hasChanges)
        await store.send(.backButtonTapped) { $0.alert = .discardChanges }
        await store.send(.alert(.dismiss)) { $0.alert = nil }

        // 아이콘만 바꿔도 마찬가지
        await store.send(.colorTapped("orange")) { $0.colorKey = "orange" }
        await store.send(.iconTapped("food")) { $0.iconKey = "food" }
        #expect(store.state.hasChanges)
        await store.send(.backButtonTapped) { $0.alert = .discardChanges }
        await store.send(.alert(.dismiss)) { $0.alert = nil }
        #expect(!dismissed.value)

        // 처음 값으로 되돌리면 바로 나간다
        await store.send(.iconTapped(TransactionCategory.customIconKey)) { $0.iconKey = TransactionCategory.customIconKey }
        #expect(!store.state.hasChanges)
        await store.send(.backButtonTapped)
        #expect(dismissed.value)
    }

    @Test func edit_changedIcon_countsAsChange_revertedDoesNot() {
        var state = CategoryFormFeature.State(mode: .edit(TransactionCategory.Default.cafe))
        state.iconKey = "food"
        #expect(state.hasChanges)
        state.iconKey = TransactionCategory.Default.cafe.iconKey
        #expect(!state.hasChanges)
    }

    @Test func delete_onlyForCustom_confirmsThenDeletesAndReports() async {
        #expect(!CategoryFormFeature.State(mode: .edit(.Default.food)).canDelete)
        #expect(!CategoryFormFeature.State().canDelete)

        let deleted = LockIsolated<TransactionCategory.ID?>(nil)
        let custom = TransactionCategory(id: UUID(9), type: .expense, name: "배달", colorKey: "orange", iconKey: "food", sortOrder: 7)
        let store = TestStore(initialState: CategoryFormFeature.State(mode: .edit(custom))) {
            CategoryFormFeature()
        } withDependencies: {
            $0.categoryClient.delete = { deleted.setValue($0) }
        }

        await store.send(\.binding.name, "배달음식") {
            $0.name = "배달음식"
            $0.isNameTouched = true
        }
        // 확인창은 저장된 이름으로 묻는다
        await store.send(.deleteButtonTapped) { $0.alert = .confirmDelete(name: "배달") }
        await store.send(.alert(.dismiss)) { $0.alert = nil }
        #expect(deleted.value == nil)

        await store.send(.deleteButtonTapped) { $0.alert = .confirmDelete(name: "배달") }
        await store.send(.alert(.presented(.confirmDelete))) {
            $0.alert = nil
            $0.isSaving = true
        }
        await store.receive(\.deleteFinished)
        await store.receive(.delegate(.deleted(custom)))
        #expect(deleted.value == custom.id)
    }

    @Test func deleteFailure_showsMessage() async {
        struct Failure: Error, LocalizedError { var errorDescription: String? { "삭제 실패" } }
        let custom = TransactionCategory(id: UUID(9), type: .expense, name: "배달", colorKey: "orange", sortOrder: 7)
        var state = CategoryFormFeature.State(mode: .edit(custom))
        state.alert = .confirmDelete(name: "배달")
        let store = TestStore(initialState: state) {
            CategoryFormFeature()
        } withDependencies: {
            $0.categoryClient.delete = { _ in throw Failure() }
        }

        await store.send(.alert(.presented(.confirmDelete))) {
            $0.alert = nil
            $0.isSaving = true
        }
        await store.receive(\.saveFailed) {
            $0.isSaving = false
            $0.errorMessage = "삭제 실패"
        }
    }
}
