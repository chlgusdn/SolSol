import ComposableArchitecture
import Domain
import Foundation

/// 예산 금액 입력 — push(탭바 숨김). 입력 화면과 같은 키패드 방식
@Reducer
public struct AmountEntryFeature {
    @ObservableState
    public struct State: Equatable {
        public var field: BudgetSettingsFeature.AmountField
        public var amount: Int
        public let initialAmount: Int
        public var shakeCount = 0
        @Presents public var alert: AlertState<Action.Alert>?

        public init(field: BudgetSettingsFeature.AmountField, amount: Int) {
            self.field = field
            self.amount = amount
            self.initialAmount = amount
        }

        public var canConfirm: Bool { amount > 0 }
        public var hasChanges: Bool { amount != initialAmount }
    }

    public enum Action: Equatable {
        case backButtonTapped
        case keypadTapped(AmountInput.Key)
        case quickAddTapped(Int)
        case confirmButtonTapped
        case alert(PresentationAction<Alert>)
        case delegate(Delegate)

        @CasePathable
        public enum Alert: Equatable, Sendable {
            case confirmDiscard
        }

        @CasePathable
        public enum Delegate: Equatable, Sendable {
            case confirmed(BudgetSettingsFeature.AmountField, Int)
        }
    }

    @Dependency(\.dismiss) var dismiss

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .backButtonTapped:
                guard state.hasChanges else {
                    return .run { [dismiss] _ in await dismiss() }
                }
                state.alert = .discardChanges
                return .none

            case let .keypadTapped(key):
                switch AmountInput.apply(key, to: state.amount) {
                case let .updated(amount): state.amount = amount
                case .overLimit: state.shakeCount += 1
                }
                return .none

            case let .quickAddTapped(delta):
                let next = state.amount + delta
                if next > Transaction.maxAmount {
                    state.shakeCount += 1
                } else {
                    state.amount = next
                }
                return .none

            case .confirmButtonTapped:
                guard state.canConfirm else { return .none }
                return .send(.delegate(.confirmed(state.field, state.amount)))

            case .alert(.presented(.confirmDiscard)):
                return .run { [dismiss] _ in await dismiss() }

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}

extension AlertState where Action == AmountEntryFeature.Action.Alert {
    public static let discardChanges = AlertState {
        TextState("작성 중인 내용을 버릴까요?")
    } actions: {
        ButtonState(role: .destructive, action: .confirmDiscard) { TextState("버리기") }
        ButtonState(role: .cancel) { TextState("계속 작성") }
    }
}
