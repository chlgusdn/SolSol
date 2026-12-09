import Clients
import ComposableArchitecture
import Domain
import Foundation
import Testing
@testable import CategoryFeature

@MainActor
struct CategoryListFeatureTests {
    private let custom = TransactionCategory(id: UUID(9), type: .expense, name: "배달", colorKey: "purple", iconKey: "food", sortOrder: 7)

    @Test func onAppear_showsExpenseCategoriesSplitIntoDefaultAndCustom() async {
        let (stream, continuation) = AsyncThrowingStream.makeStream(of: [TransactionCategory].self)
        let store = TestStore(initialState: CategoryListFeature.State()) {
            CategoryListFeature()
        } withDependencies: {
            $0.categoryClient.observeAll = { stream }
        }

        let task = await store.send(.onAppear)
        // 미분류는 관리 목록에 보이지 않는다
        continuation.yield(TransactionCategory.Default.all + [custom, .Default.uncategorized])
        await store.receive(\.categoriesChanged) {
            $0.categories = TransactionCategory.Default.expenses + [self.custom]
        }
        #expect(store.state.defaultCategories == TransactionCategory.Default.expenses)
        #expect(store.state.customCategories == [custom])

        continuation.finish()
        await task.finish()
    }

    @Test func loadFailure_showsMessage() async {
        struct Failure: Error, LocalizedError { var errorDescription: String? { "실패" } }
        let store = TestStore(initialState: CategoryListFeature.State()) {
            CategoryListFeature()
        } withDependencies: {
            $0.categoryClient.observeAll = { AsyncThrowingStream { $0.finish(throwing: Failure()) } }
        }

        await store.send(.onAppear)
        await store.receive(\.loadFailed) { $0.loadErrorMessage = "실패" }
    }

    @Test func taps_sendDelegates() async {
        let store = TestStore(initialState: CategoryListFeature.State()) { CategoryListFeature() }

        await store.send(.categoryTapped(custom))
        await store.receive(.delegate(.edit(custom)))
        await store.send(.addButtonTapped)
        await store.receive(.delegate(.add))
    }
}
