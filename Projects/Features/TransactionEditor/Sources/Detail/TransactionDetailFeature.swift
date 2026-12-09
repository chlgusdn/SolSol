import Clients
import ComposableArchitecture
import Domain
import Foundation

/// 거래 상세 (읽기 전용) — 우측 "수정"으로 입력 화면, 아래 "내역 삭제"로 확인 후 삭제
@Reducer
public struct TransactionDetailFeature {
    @ObservableState
    public struct State: Equatable {
        public var transaction: Transaction
        public var isDeleting = false
        @Presents public var alert: AlertState<Action.Alert>?

        public init(transaction: Transaction) {
            self.transaction = transaction
        }
    }

    public enum Action: Equatable {
        case editButtonTapped
        case deleteButtonTapped
        /// 수정 화면에서 저장하고 돌아왔을 때 (App이 보낸다)
        case transactionUpdated(Transaction)
        case deleteFailed(String)
        case alert(PresentationAction<Alert>)
        case delegate(Delegate)

        public enum Alert: Equatable, Sendable {
            case confirmDelete
        }

        @CasePathable
        public enum Delegate: Equatable, Sendable {
            case edit(Transaction)
            case deleted(Transaction)
        }
    }

    @Dependency(\.transactionClient) var transactionClient

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .editButtonTapped:
                guard !state.isDeleting else { return .none }
                return .send(.delegate(.edit(state.transaction)))

            case .deleteButtonTapped:
                guard !state.isDeleting else { return .none }
                state.alert = .deleteConfirmation
                return .none

            case let .transactionUpdated(transaction):
                state.transaction = transaction
                return .none

            case .alert(.presented(.confirmDelete)):
                state.isDeleting = true
                let transaction = state.transaction
                return .run { [transactionClient] send in
                    try await transactionClient.delete(id: transaction.id)
                    await send(.delegate(.deleted(transaction)))
                } catch: { error, send in
                    await send(.deleteFailed(error.localizedDescription))
                }

            case let .deleteFailed(message):
                state.isDeleting = false
                state.alert = AlertState { TextState("삭제하지 못했어요") } message: { TextState(message) }
                return .none

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}

extension AlertState where Action == TransactionDetailFeature.Action.Alert {
    static var deleteConfirmation: Self {
        AlertState {
            TextState("이 내역을 삭제할까요?")
        } actions: {
            ButtonState(role: .destructive, action: .confirmDelete) { TextState("삭제") }
            ButtonState(role: .cancel) { TextState("취소") }
        } message: {
            TextState("삭제한 내역은 되돌릴 수 없어요")
        }
    }
}
