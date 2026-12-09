import Clients
import ComposableArchitecture
import Domain
import Foundation

/// 카테고리 추가·편집 — 이름(8자) + 아이콘 + 색 6종 + 실시간 칩 미리보기.
/// 거래 입력의 "+ 카테고리 추가"와 설정의 카테고리 관리가 함께 push한다
@Reducer
public struct CategoryFormFeature {
    @ObservableState
    public struct State: Equatable {
        public enum Mode: Equatable, Sendable {
            case add
            case edit(TransactionCategory)
        }

        public enum NameIssue: Equatable, Sendable {
            case empty
            case tooLong
            case duplicate
            case reserved
        }

        public let mode: Mode
        public var name: String
        /// DesignSystem `SDIcon`의 case 이름
        public var iconKey: String
        /// DesignSystem `SDCategoryColor`의 rawValue
        public var colorKey: String
        /// 추가 모드에서 처음 고른 색 — 색만 바꾸고 나가도 버리기 확인을 띄우려고 기억한다
        public let initialColorKey: String
        /// 중복 검사용 다른 카테고리 이름 (onAppear에 불러온다)
        public var otherNames: Set<String> = []
        /// 이름 칸을 한 번이라도 고쳤는지 — 처음 연 빈 칸에는 "입력해 주세요"를 띄우지 않는다
        public var isNameTouched = false
        public var isSaving = false
        public var errorMessage: String?
        @Presents public var alert: AlertState<Action.Alert>?

        public init(mode: Mode = .add, defaultColorKey: String = "orange") {
            self.mode = mode
            switch mode {
            case .add:
                self.name = ""
                self.iconKey = TransactionCategory.customIconKey
                self.colorKey = defaultColorKey
                self.initialColorKey = defaultColorKey
            case let .edit(category):
                self.name = category.name
                self.iconKey = category.iconKey
                self.colorKey = category.colorKey
                self.initialColorKey = category.colorKey
            }
        }

        public var isEditing: Bool { mode != .add }

        /// 사용자 카테고리만 지울 수 있다 (기본 6종은 편집만)
        public var canDelete: Bool {
            if case let .edit(category) = mode { !category.isDefault } else { false }
        }
        public var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
        /// DB `length()`와 같게 유니코드 스칼라 개수로 센다
        public var nameLength: Int { trimmedName.unicodeScalars.count }

        public var nameIssue: NameIssue? {
            if trimmedName.isEmpty { return .empty }
            if nameLength > TransactionCategory.nameLimit { return .tooLong }
            if TransactionCategory.reservedNames.contains(where: isSameName) { return .reserved }
            if otherNames.contains(where: isSameName) { return .duplicate }
            return nil
        }

        /// 앞뒤 공백을 자르고 대소문자를 무시해 같은 이름인지 본다 ("Netflix" == "netflix ")
        private func isSameName(_ other: String) -> Bool {
            other.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(trimmedName) == .orderedSame
        }

        public var hasChanges: Bool {
            switch mode {
            case .add:
                !trimmedName.isEmpty || iconKey != TransactionCategory.customIconKey || colorKey != initialColorKey
            case let .edit(original):
                trimmedName != original.name || iconKey != original.iconKey || colorKey != original.colorKey
            }
        }

        public var canSave: Bool {
            TransactionCategory.validatedName(name) != nil && nameIssue == nil && hasChanges && !isSaving
        }

        /// 미리보기 칩 이름 — 비어 있으면 자리 표시 문구
        public var previewName: String { trimmedName.isEmpty ? "카테고리 이름" : trimmedName }
    }

    public enum Action: BindableAction, Equatable {
        case onAppear
        case backButtonTapped
        case deleteButtonTapped
        case categoriesLoaded([TransactionCategory])
        case iconTapped(String)
        case colorTapped(String)
        case saveButtonTapped
        case saveFailed(String)
        case deleteFinished(TransactionCategory)
        case binding(BindingAction<State>)
        case alert(PresentationAction<Alert>)
        case delegate(Delegate)

        @CasePathable
        public enum Alert: Equatable, Sendable {
            case confirmDiscard
            case confirmDelete
        }

        @CasePathable
        public enum Delegate: Equatable, Sendable {
            case saved(TransactionCategory, isNew: Bool)
            case deleted(TransactionCategory)
        }
    }

    @Dependency(\.categoryClient) var categoryClient
    @Dependency(\.uuid) var uuid
    @Dependency(\.dismiss) var dismiss

    public init() {}

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .binding(\.name):
                state.isNameTouched = true
                state.errorMessage = nil
                return .none

            case .binding:
                state.errorMessage = nil
                return .none

            case .backButtonTapped:
                guard state.hasChanges, !state.isSaving else {
                    return .run { [dismiss] _ in await dismiss() }
                }
                state.alert = .discardChanges
                return .none

            case .alert(.presented(.confirmDiscard)):
                return .run { [dismiss] _ in await dismiss() }

            case .deleteButtonTapped:
                guard state.canDelete, !state.isSaving else { return .none }
                state.alert = .confirmDelete(name: state.originalName)
                return .none

            case .alert(.presented(.confirmDelete)):
                guard case let .edit(category) = state.mode, state.canDelete else { return .none }
                state.isSaving = true
                state.errorMessage = nil
                return .run { [categoryClient] send in
                    try await categoryClient.delete(id: category.id)
                    await send(.deleteFinished(category))
                } catch: { error, send in
                    await send(.saveFailed(error.localizedDescription))
                }

            case let .deleteFinished(category):
                return .send(.delegate(.deleted(category)))

            case .onAppear:
                return .run { [categoryClient] send in
                    await send(.categoriesLoaded(try await categoryClient.fetchAll()))
                } catch: { _, _ in
                    // 중복 검사만 못 할 뿐이다 — 같은 이름은 DB가 막지 않으므로 저장은 그대로 허용한다
                }

            case let .categoriesLoaded(categories):
                let selfID: TransactionCategory.ID? = if case let .edit(category) = state.mode { category.id } else { nil }
                state.otherNames = Set(categories.filter { $0.id != selfID }.map(\.name))
                return .none

            case let .iconTapped(key):
                state.iconKey = key
                return .none

            case let .colorTapped(key):
                state.colorKey = key
                return .none

            case .saveButtonTapped:
                guard state.canSave, let name = TransactionCategory.validatedName(state.name) else { return .none }
                state.isSaving = true
                state.errorMessage = nil
                switch state.mode {
                case .add:
                    // sortOrder는 DAO가 같은 유형의 맨 뒤로 정한다
                    let category = TransactionCategory(
                        id: uuid(), type: .expense, name: name,
                        colorKey: state.colorKey, iconKey: state.iconKey, sortOrder: 0
                    )
                    return .run { [categoryClient] send in
                        try await categoryClient.add(category: category)
                        await send(.delegate(.saved(category, isNew: true)))
                    } catch: { error, send in
                        await send(.saveFailed(error.localizedDescription))
                    }
                case let .edit(original):
                    var category = original
                    category.name = name
                    category.iconKey = state.iconKey
                    category.colorKey = state.colorKey
                    return .run { [categoryClient, category] send in
                        try await categoryClient.update(category: category)
                        await send(.delegate(.saved(category, isNew: false)))
                    } catch: { error, send in
                        await send(.saveFailed(error.localizedDescription))
                    }
                }

            case let .saveFailed(message):
                state.isSaving = false
                state.errorMessage = message
                return .none

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}

extension CategoryFormFeature.State {
    /// 지우기 확인창에는 편집 중인 이름이 아니라 저장된 이름을 보인다
    var originalName: String {
        if case let .edit(category) = mode { category.name } else { trimmedName }
    }
}

extension AlertState where Action == CategoryFormFeature.Action.Alert {
    public static func confirmDelete(name: String) -> Self {
        AlertState {
            TextState("'\(name)' 카테고리를 삭제할까요?")
        } actions: {
            ButtonState(role: .destructive, action: .confirmDelete) { TextState("삭제") }
            ButtonState(role: .cancel) { TextState("취소") }
        } message: {
            TextState("기존 거래는 '미분류'로 바뀌어요")
        }
    }

    public static let discardChanges = AlertState {
        TextState("작성 중인 내용을 버릴까요?")
    } actions: {
        ButtonState(role: .destructive, action: .confirmDiscard) { TextState("버리기") }
        ButtonState(role: .cancel) { TextState("계속 작성") }
    }
}
