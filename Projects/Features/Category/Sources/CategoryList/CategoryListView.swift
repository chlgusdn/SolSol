import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

public struct CategoryListView: View {
    let store: StoreOf<CategoryListFeature>

    public init(store: StoreOf<CategoryListFeature>) {
        self.store = store
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SDSpacing.xl) {
                if let message = store.loadErrorMessage {
                    Text("카테고리를 불러오지 못했어요. \(message)")
                        .font(.sd.footnote)
                        .foregroundStyle(DesignSystemAsset.caution.swiftUIColor)
                }
                section("기본 카테고리", footer: "기본 카테고리는 이름·아이콘·색만 바꿀 수 있어요", categories: store.defaultCategories)
                if !store.customCategories.isEmpty {
                    section("내가 만든 카테고리", footer: nil, categories: store.customCategories)
                }
            }
            .padding(SDSpacing.page)
        }
        .safeAreaInset(edge: .bottom) {
            Button("카테고리 추가") { store.send(.addButtonTapped) }
                .buttonStyle(.sdPrimary)
                .padding(.horizontal, SDSpacing.page)
                .padding(.vertical, SDSpacing.s)
                .background(DesignSystemAsset.background.swiftUIColor)
        }
        .sdScreen()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("카테고리 관리")
                    .font(.sd.displayBody)
                    .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .onAppear { store.send(.onAppear) }
    }

    private func section(_ title: String, footer: String?, categories: [TransactionCategory]) -> some View {
        VStack(alignment: .leading, spacing: SDSpacing.s) {
            Text(title)
                .font(.sd.footnote)
                .foregroundStyle(DesignSystemAsset.textSecondary.swiftUIColor)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(categories) { category in
                    CategoryRow(category: category) { store.send(.categoryTapped(category)) }
                    if category.id != categories.last?.id {
                        Divider().overlay(DesignSystemAsset.border.swiftUIColor)
                    }
                }
            }
            .padding(.horizontal, SDSpacing.l)
            .background(RoundedRectangle(cornerRadius: SDRadius.m).fill(DesignSystemAsset.surface.swiftUIColor))
            if let footer {
                Text(footer)
                    .font(.sd.caption)
                    .foregroundStyle(DesignSystemAsset.textSecondary.swiftUIColor)
            }
        }
    }
}

private struct CategoryRow: View {
    let category: TransactionCategory
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: SDSpacing.m) {
                SDIcon(key: category.iconKey).image
                    .font(.system(size: SDSize.iconS, weight: .semibold))
                    .foregroundStyle(DesignSystemAsset.onPrimary.swiftUIColor)
                    .frame(width: SDSize.iconXL - SDSpacing.s, height: SDSize.iconXL - SDSpacing.s)
                    .background(Circle().fill((SDCategoryColor(rawValue: category.colorKey) ?? .brand).color))
                    .accessibilityHidden(true)
                Text(category.name)
                    .font(.sd.body)
                    .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                Spacer(minLength: SDSpacing.s)
                SDIcon.chevronRight.image
                    .font(.system(size: SDSize.iconS - SDSpacing.xs, weight: .semibold))
                    .foregroundStyle(DesignSystemAsset.inactive.swiftUIColor)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, SDSpacing.m)
            .frame(minHeight: SDSize.touchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("편집")
    }
}

#Preview {
    NavigationStack {
        CategoryListView(store: Store(initialState: CategoryListFeature.State()) { CategoryListFeature() })
    }
}
