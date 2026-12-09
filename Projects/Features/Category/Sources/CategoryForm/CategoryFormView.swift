import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

public struct CategoryFormView: View {
    @Bindable var store: StoreOf<CategoryFormFeature>
    @FocusState private var isNameFocused: Bool

    public init(store: StoreOf<CategoryFormFeature>) {
        self.store = store
    }

    private var color: SDCategoryColor { SDCategoryColor(rawValue: store.colorKey) ?? .brand }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SDSpacing.xxl) {
                SDCategoryChip(store.previewName, color: color, icon: SDIcon(key: store.iconKey), isSelected: true) {}
                    .allowsHitTesting(false)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, SDSpacing.l)
                    .background(RoundedRectangle(cornerRadius: SDRadius.m).fill(DesignSystemAsset.surface.swiftUIColor))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("미리보기, \(store.previewName)")

                section("이름") { nameField }
                section("아이콘") { iconGrid }
                section("색상") { palette }

                if store.canDelete {
                    Button("카테고리 삭제") { store.send(.deleteButtonTapped) }
                        .font(.sd.callout)
                        .foregroundStyle(DesignSystemAsset.caution.swiftUIColor)
                        .frame(maxWidth: .infinity, minHeight: SDSize.touchTarget)
                        .disabled(store.isSaving)
                }
            }
            .padding(SDSpacing.page)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Button(store.isEditing ? "저장" : "추가하기") {
                isNameFocused = false
                store.send(.saveButtonTapped)
            }
            .buttonStyle(.sdPrimary)
            .disabled(!store.canSave)
            .padding(.horizontal, SDSpacing.page)
            .padding(.vertical, SDSpacing.s)
            .background(DesignSystemAsset.background.swiftUIColor)
        }
        .sdScreen()
        .sdDiscardableBack(hasChanges: store.hasChanges) { store.send(.backButtonTapped) }
        .alert($store.scope(state: \.alert, action: \.alert))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(store.isEditing ? "카테고리 편집" : "카테고리 추가")
                    .font(.sd.displayBody)
                    .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .onAppear {
            store.send(.onAppear)
            if !store.isEditing { isNameFocused = true }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: SDSpacing.s) {
            Text(title)
                .font(.sd.footnote)
                .foregroundStyle(DesignSystemAsset.textSecondary.swiftUIColor)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: SDSpacing.xs) {
            HStack {
                // 한글 조합 중에 글자를 자르지 않는다 — 초과는 카운터와 저장 비활성으로만 알린다
                TextField("이름을 입력해요", text: $store.name)
                    .font(.sd.body)
                    .focused($isNameFocused)
                    .submitLabel(.done)
                Text("\(store.nameLength)/\(TransactionCategory.nameLimit)")
                    .font(.sd.caption)
                    .foregroundStyle(
                        store.nameIssue == .tooLong
                            ? DesignSystemAsset.caution.swiftUIColor
                            : DesignSystemAsset.textSecondary.swiftUIColor
                    )
            }
            .padding(SDSpacing.m)
            .background(RoundedRectangle(cornerRadius: SDRadius.s).fill(DesignSystemAsset.surface.swiftUIColor))

            if let message = issueMessage ?? store.errorMessage {
                Text(message)
                    .font(.sd.caption)
                    .foregroundStyle(DesignSystemAsset.caution.swiftUIColor)
            }
        }
    }

    private var issueMessage: String? {
        switch store.nameIssue {
        case .empty: store.isNameTouched ? "카테고리 이름을 입력해 주세요" : nil
        case .tooLong: "\(TransactionCategory.nameLimit)자까지 입력할 수 있어요"
        case .duplicate: "이미 있는 이름이에요"
        case .reserved: "'\(store.trimmedName)'은 쓸 수 없는 이름이에요"
        case nil: nil
        }
    }

    private var iconGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SDSpacing.s), count: 4), spacing: SDSpacing.s) {
            ForEach(SDIcon.categoryIcons, id: \.self) { icon in
                let isSelected = store.iconKey == icon.key
                Button {
                    isNameFocused = false
                    store.send(.iconTapped(icon.key))
                } label: {
                    icon.image
                        .font(.system(size: SDSize.iconM, weight: .semibold))
                        .foregroundStyle(isSelected ? DesignSystemAsset.onPrimary.swiftUIColor : DesignSystemAsset.textPrimary.swiftUIColor)
                        .frame(maxWidth: .infinity, minHeight: SDSize.touchTarget + SDSpacing.s)
                        .background(
                            RoundedRectangle(cornerRadius: SDRadius.s)
                                .fill(isSelected ? color.color : DesignSystemAsset.surface.swiftUIColor)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(icon.accessibilityName)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private var palette: some View {
        HStack(spacing: SDSpacing.s) {
            ForEach(SDCategoryColor.palette, id: \.self) { option in
                let isSelected = store.colorKey == option.rawValue
                Button {
                    isNameFocused = false
                    store.send(.colorTapped(option.rawValue))
                } label: {
                    Circle()
                        .fill(option.color)
                        .frame(width: SDSize.iconXL - SDSpacing.s, height: SDSize.iconXL - SDSpacing.s)
                        .padding(SDSpacing.xs)
                        .overlay(Circle().strokeBorder(isSelected ? option.color : .clear, lineWidth: SDSize.borderThick))
                        .frame(maxWidth: .infinity, minHeight: SDSize.touchTarget)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.displayName)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

private extension SDIcon {
    var accessibilityName: String {
        switch self {
        case .food: "식사"
        case .cafe: "커피"
        case .transport: "버스"
        case .shopping: "쇼핑백"
        case .leisure: "산책"
        case .repeat: "반복"
        case .money: "돈"
        default: "태그"
        }
    }
}

#Preview("추가") {
    NavigationStack {
        CategoryFormView(store: Store(initialState: CategoryFormFeature.State()) { CategoryFormFeature() })
    }
}

#Preview("편집") {
    NavigationStack {
        CategoryFormView(
            store: Store(initialState: CategoryFormFeature.State(mode: .edit(TransactionCategory.Default.cafe))) {
                CategoryFormFeature()
            }
        )
    }
}
