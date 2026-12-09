import Clients
import ComposableArchitecture
import Core
import Domain
import Foundation

/// 수익/지출 입력·수정 — 키패드 금액 + 카테고리·제목·메모·날짜·고정 지출
@Reducer
public struct TransactionEditorFeature {
    @ObservableState
    public struct State: Equatable {
        public enum Mode: Equatable, Sendable {
            case create
            case edit(Transaction.ID)
        }

        /// 화면 아래 패널 — 키패드·달력·시스템 키보드(`focusedField`)는 한 번에 하나만 열린다
        public enum Panel: Equatable, Sendable {
            case keypad
            case calendar
        }

        public enum Field: Hashable, Sendable {
            case title
            case memo
        }

        /// 버리기 확인용 — 화면을 열 때와 비교한다
        public struct Draft: Equatable, Sendable {
            var type: TransactionType
            var amount: Int
            var title: String
            var memo: String
            var categoryID: TransactionCategory.ID
            var date: Date
            var isFixed: Bool
        }

        public var mode: Mode
        public var type: TransactionType
        public var amount: Int
        public var title: String
        public var memo: String
        public var categoryID: TransactionCategory.ID
        /// 선택 가능한 지출 카테고리 (onAppear에 DB에서 불러온다)
        public var expenseCategories: [TransactionCategory] = TransactionCategory.Default.expenses
        public var date: Date
        public var isFixed: Bool
        public var isSaving = false
        public var isSaved = false
        public var shakeCount = 0
        public var toast: String?
        public var panel: Panel?
        public var focusedField: Field?
        public private(set) var initialDraft: Draft
        @Presents public var alert: AlertState<Action.Alert>?

        /// 새 거래 작성
        public init(date: Date, type: TransactionType = .expense) {
            self.mode = .create
            self.type = type
            self.amount = 0
            self.title = ""
            self.memo = ""
            let categoryID = type == .income ? TransactionCategory.Default.income.id : TransactionCategory.Default.food.id
            self.categoryID = categoryID
            self.date = date
            self.isFixed = false
            // 새 입력은 금액부터 넣으므로 키패드를 연 채로 시작한다
            self.panel = .keypad
            self.initialDraft = Draft(
                type: type, amount: 0, title: "", memo: "", categoryID: categoryID, date: date, isFixed: false
            )
        }

        /// 기존 거래 수정
        public init(transaction: Transaction) {
            self.mode = .edit(transaction.id)
            self.type = transaction.type
            self.amount = transaction.amount
            self.title = transaction.title
            self.memo = transaction.memo
            self.categoryID = transaction.category.id
            self.date = transaction.date
            self.isFixed = transaction.isFixed
            self.panel = nil
            self.initialDraft = Draft(
                type: transaction.type, amount: transaction.amount, title: transaction.title, memo: transaction.memo,
                categoryID: transaction.category.id, date: transaction.date, isFixed: transaction.isFixed
            )
            if transaction.type == .expense, !expenseCategories.contains(transaction.category) {
                expenseCategories.append(transaction.category)
            }
        }

        public var isEditing: Bool { mode != .create }
        public var canSave: Bool { amount > 0 && !isSaving }

        public var draft: Draft {
            Draft(type: type, amount: amount, title: title, memo: memo, categoryID: categoryID, date: date, isFixed: isFixed)
        }

        /// 저장 전까지 처음과 달라졌으면 나갈 때 버리기 확인을 한다
        public var hasChanges: Bool { !isSaved && draft != initialDraft }

        public var availableCategories: [TransactionCategory] {
            switch type {
            case .income: [TransactionCategory.Default.income]
            case .expense: expenseCategories
            }
        }

        public var selectedCategory: TransactionCategory {
            availableCategories.first { $0.id == categoryID }
                ?? availableCategories.first
                ?? TransactionCategory.Default.food
        }
    }

    public enum Action: BindableAction, Equatable {
        case binding(BindingAction<State>)
        case onAppear
        case backButtonTapped
        case amountTapped
        case backgroundTapped
        case categoriesLoaded([TransactionCategory])
        case categoriesLoadFailed(String)
        case typeChanged(TransactionType)
        case keypadTapped(AmountInput.Key)
        case categoryTapped(TransactionCategory.ID)
        case addCategoryButtonTapped
        /// 카테고리 추가 화면에서 저장하고 돌아왔을 때 (App이 보낸다)
        case categoryAdded(TransactionCategory)
        case fixedToggled
        case dateRowTapped
        case dateSelected(Date)
        case saveButtonTapped
        case saveFinished(Transaction)
        case saveFailed(String)
        case alert(PresentationAction<Alert>)
        case delegate(Delegate)

        @CasePathable
        public enum Alert: Equatable, Sendable {
            case confirmDiscard
        }

        @CasePathable
        public enum Delegate: Equatable, Sendable {
            case saved(Transaction, isNew: Bool)
            case addCategory
        }
    }

    @Dependency(\.transactionClient) var transactionClient
    @Dependency(\.categoryClient) var categoryClient
    @Dependency(\.uuid) var uuid
    @Dependency(\.dismiss) var dismiss

    public init() {}

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .binding(\.memo):
                if state.memo.count > Transaction.memoLimit {
                    state.memo = String(state.memo.prefix(Transaction.memoLimit))
                }
                return .none

            case .binding(\.focusedField):
                if state.focusedField != nil { state.panel = nil }
                return .none

            case .binding:
                return .none

            case .backButtonTapped:
                guard state.hasChanges else {
                    return .run { [dismiss] _ in await dismiss() }
                }
                state.focusedField = nil
                state.alert = .discardChanges
                return .none

            case .amountTapped:
                state.focusedField = nil
                state.panel = .keypad
                return .none

            case .backgroundTapped:
                state.focusedField = nil
                return .none

            case .onAppear:
                return .run { [categoryClient] send in
                    await send(.categoriesLoaded(try await categoryClient.fetchAll()))
                } catch: { error, send in
                    await send(.categoriesLoadFailed(error.localizedDescription))
                }

            case let .categoriesLoaded(categories):
                // "미분류"는 고를 수 없다 — 이미 미분류인 거래를 고칠 때만 선택된 채로 보인다
                var expenses = categories.filter { $0.type == .expense && (!$0.isSystem || $0.id == state.categoryID) }
                // 수정 중인 거래의 카테고리는 목록에 없더라도 유지한다
                if state.type == .expense, !expenses.contains(where: { $0.id == state.categoryID }),
                   let current = state.expenseCategories.first(where: { $0.id == state.categoryID }) {
                    expenses.append(current)
                }
                state.expenseCategories = expenses
                return .none

            case let .categoriesLoadFailed(message):
                state.alert = AlertState {
                    TextState("카테고리를 불러오지 못했어요")
                } message: {
                    TextState(message)
                }
                return .none

            case let .typeChanged(type):
                state.focusedField = nil
                state.type = type
                if type == .income { state.isFixed = false }
                if !state.availableCategories.contains(where: { $0.id == state.categoryID }) {
                    state.categoryID = state.availableCategories.first?.id ?? TransactionCategory.Default.food.id
                }
                return .none

            case let .keypadTapped(key):
                switch AmountInput.apply(key, to: state.amount) {
                case let .updated(amount):
                    state.amount = amount
                case .overLimit:
                    state.shakeCount += 1
                    state.toast = "최대 \(Transaction.maxAmount.wonFormatted)까지 입력할 수 있어요"
                }
                return .none

            case let .categoryTapped(id):
                state.focusedField = nil
                state.categoryID = id
                state.expenseCategories.removeAll { $0.isSystem && $0.id != id }
                return .none

            case .addCategoryButtonTapped:
                state.focusedField = nil
                return .send(.delegate(.addCategory))

            case let .categoryAdded(category):
                if !state.expenseCategories.contains(where: { $0.id == category.id }) {
                    state.expenseCategories.append(category)
                }
                state.categoryID = category.id
                return .none

            case .fixedToggled:
                state.focusedField = nil
                state.isFixed.toggle()
                return .none

            case .dateRowTapped:
                state.focusedField = nil
                state.panel = state.panel == .calendar ? nil : .calendar
                return .none

            case let .dateSelected(day):
                state.date = day.settingTime(from: state.date)
                state.panel = nil
                return .none

            case .saveButtonTapped:
                guard state.canSave, !state.isSaved else { return .none }
                state.focusedField = nil
                state.isSaving = true
                let id: Transaction.ID = switch state.mode {
                case .create: uuid()
                case let .edit(id): id
                }
                let title = state.title.trimmingCharacters(in: .whitespacesAndNewlines)
                let transaction = Transaction(
                    id: id,
                    type: state.type,
                    amount: state.amount,
                    category: state.selectedCategory,
                    title: title.isEmpty ? Transaction.defaultTitle(for: state.type) : title,
                    memo: String(state.memo.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Transaction.memoLimit)),
                    date: state.date,
                    isFixed: state.type == .expense && state.isFixed
                )
                return .run { [transactionClient] send in
                    try await transactionClient.save(transaction: transaction)
                    await send(.saveFinished(transaction))
                } catch: { error, send in
                    await send(.saveFailed(error.localizedDescription))
                }

            case let .saveFinished(transaction):
                // 부모가 토스트 후 화면을 옮길 때까지 다시 저장되지 않도록 isSaving을 유지한다
                state.isSaved = true
                return .send(.delegate(.saved(transaction, isNew: !state.isEditing)))

            case let .saveFailed(message):
                state.isSaving = false
                state.alert = AlertState {
                    TextState("저장하지 못했어요")
                } message: {
                    TextState(message)
                }
                return .none

            case .alert(.presented(.confirmDiscard)):
                return .run { [dismiss] _ in await dismiss() }

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}


extension AlertState where Action == TransactionEditorFeature.Action.Alert {
    public static let discardChanges = AlertState {
        TextState("작성 중인 내용을 버릴까요?")
    } actions: {
        ButtonState(role: .destructive, action: .confirmDiscard) { TextState("버리기") }
        ButtonState(role: .cancel) { TextState("계속 작성") }
    }
}
