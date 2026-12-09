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
        /// 중복 검사용 다른 카테고리 이름 (onAppear에 불러온다)
        public var otherNames: Set<String> = []
        public var isSaving = false
        public var errorMessage: String?

        public init(mode: Mode = .add, defaultColorKey: String = "amber") {
            self.mode = mode
            switch mode {
            case .add:
                self.name = ""
                self.iconKey = TransactionCategory.customIconKey
                self.colorKey = defaultColorKey
            case let .edit(category):
                self.name = category.name
                self.iconKey = category.iconKey
                self.colorKey = category.colorKey
            }
        }

        public var isEditing: Bool { mode != .add }
        public var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
        /// DB `length()`와 같게 유니코드 스칼라 개수로 센다
        public var nameLength: Int { trimmedName.unicodeScalars.count }

        public var nameIssue: NameIssue? {
            if nameLength > TransactionCategory.nameLimit { return .tooLong }
            if TransactionCategory.reservedNames.contains(trimmedName) { return .reserved }
            if otherNames.contains(trimmedName) { return .duplicate }
            return nil
        }

        public var hasChanges: Bool {
            switch mode {
            case .add: !trimmedName.isEmpty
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
        case binding(BindingAction<State>)
        case onAppear
        case categoriesLoaded([TransactionCategory])
        case iconTapped(String)
        case colorTapped(String)
        case saveButtonTapped
        case saveFailed(String)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable, Sendable {
            case saved(TransactionCategory, isNew: Bool)
        }
    }

    @Dependency(\.categoryClient) var categoryClient
    @Dependency(\.uuid) var uuid

    public init() {}

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .binding:
                state.errorMessage = nil
                return .none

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

            case .delegate:
                return .none
            }
        }
    }
}
