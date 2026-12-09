import Clients
import ComposableArchitecture
import Domain
import Foundation

/// 카테고리 관리 목록 — 지출 카테고리(기본 6종 + 사용자 추가). 행을 누르면 편집, 아래 CTA로 추가
@Reducer
public struct CategoryListFeature {
    @ObservableState
    public struct State: Equatable {
        public var categories: [TransactionCategory] = []
        public var loadErrorMessage: String?

        public init() {}

        public var defaultCategories: [TransactionCategory] { categories.filter(\.isDefault) }
        public var customCategories: [TransactionCategory] { categories.filter { !$0.isDefault } }
    }

    public enum Action: Equatable {
        case onAppear
        case categoriesChanged([TransactionCategory])
        case loadFailed(String)
        case categoryTapped(TransactionCategory)
        case addButtonTapped
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable, Sendable {
            case add
            case edit(TransactionCategory)
        }
    }

    @Dependency(\.categoryClient) var categoryClient

    private enum CancelID { case observation }

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .onAppear:
                return .run { [categoryClient] send in
                    for try await categories in categoryClient.observeAll() {
                        await send(.categoriesChanged(categories))
                    }
                } catch: { error, send in
                    await send(.loadFailed(error.localizedDescription))
                }
                .cancellable(id: CancelID.observation, cancelInFlight: true)

            case let .categoriesChanged(categories):
                state.categories = categories.filter { $0.type == .expense && !$0.isSystem }
                state.loadErrorMessage = nil
                return .none

            case let .loadFailed(message):
                state.loadErrorMessage = message
                return .none

            case let .categoryTapped(category):
                return .send(.delegate(.edit(category)))

            case .addButtonTapped:
                return .send(.delegate(.add))

            case .delegate:
                return .none
            }
        }
    }
}
