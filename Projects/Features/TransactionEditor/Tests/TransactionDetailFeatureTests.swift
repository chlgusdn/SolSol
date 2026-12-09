import Clients
import ComposableArchitecture
import Domain
import Foundation
import Testing
@testable import TransactionEditorFeature

@MainActor
struct TransactionDetailFeatureTests {
    private let lunch = Domain.Transaction(
        id: UUID(1), type: .expense, amount: 12_000, category: .Default.food,
        title: "점심", memo: "회사 앞 국밥", date: Date(timeIntervalSince1970: 1_800_000_000)
    )

    @Test func edit_sendsDelegateWithCurrentTransaction() async {
        let store = TestStore(initialState: TransactionDetailFeature.State(transaction: lunch)) { TransactionDetailFeature() }

        await store.send(.editButtonTapped)
        await store.receive(.delegate(.edit(lunch)))
    }

    @Test func transactionUpdated_replacesShownContent() async {
        var edited = lunch
        edited.amount = 9_000
        edited.memo = ""
        let store = TestStore(initialState: TransactionDetailFeature.State(transaction: lunch)) { TransactionDetailFeature() }

        await store.send(.transactionUpdated(edited)) { $0.transaction = edited }
    }

    @Test func delete_confirmsThenDeletesAndSendsDelegate() async {
        let deleted = LockIsolated<Domain.Transaction.ID?>(nil)
        let store = TestStore(initialState: TransactionDetailFeature.State(transaction: lunch)) {
            TransactionDetailFeature()
        } withDependencies: {
            $0.transactionClient.delete = { deleted.setValue($0) }
        }

        await store.send(.deleteButtonTapped) { $0.alert = .deleteConfirmation }
        await store.send(.alert(.presented(.confirmDelete))) {
            $0.alert = nil
            $0.isDeleting = true
        }
        await store.receive(.delegate(.deleted(lunch)))
        #expect(deleted.value == lunch.id)
        // 삭제 중에는 수정·삭제를 다시 받지 않는다
        await store.send(.editButtonTapped)
        await store.send(.deleteButtonTapped)
    }

    @Test func deleteCancel_keepsTransaction() async {
        let store = TestStore(initialState: TransactionDetailFeature.State(transaction: lunch)) { TransactionDetailFeature() }

        await store.send(.deleteButtonTapped) { $0.alert = .deleteConfirmation }
        await store.send(.alert(.dismiss)) { $0.alert = nil }
    }

    @Test func deleteFailure_showsAlertAndAllowsRetry() async {
        struct Failure: Error, LocalizedError { var errorDescription: String? { "잠겨 있어요" } }
        let store = TestStore(initialState: TransactionDetailFeature.State(transaction: lunch)) {
            TransactionDetailFeature()
        } withDependencies: {
            $0.transactionClient.delete = { _ in throw Failure() }
        }

        await store.send(.deleteButtonTapped) { $0.alert = .deleteConfirmation }
        await store.send(.alert(.presented(.confirmDelete))) {
            $0.alert = nil
            $0.isDeleting = true
        }
        await store.receive(\.deleteFailed) {
            $0.isDeleting = false
            $0.alert = AlertState { TextState("삭제하지 못했어요") } message: { TextState("잠겨 있어요") }
        }
    }
}
