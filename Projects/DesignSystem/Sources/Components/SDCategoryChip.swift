import SwiftUI

/// 카테고리 칩 — 색 점 + 라벨. 선택 시 색 테두리와 연한 배경
public struct SDCategoryChip: View {
    private let title: String
    private let color: SDCategoryColor
    private let icon: SDIcon?
    private let isSelected: Bool
    private let action: () -> Void

    /// `icon`이 있으면 색 점 대신 색 원 안의 아이콘을 보인다 (카테고리 추가 화면 미리보기)
    public init(_ title: String, color: SDCategoryColor, icon: SDIcon? = nil, isSelected: Bool, action: @escaping () -> Void) {
        self.title = title
        self.color = color
        self.icon = icon
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: SDSpacing.xs) {
                if let icon {
                    icon.image
                        .font(.system(size: SDSize.iconS - SDSpacing.xs, weight: .semibold))
                        .foregroundStyle(DesignSystemAsset.onPrimary.swiftUIColor)
                        .frame(width: SDSize.iconM, height: SDSize.iconM)
                        .background(Circle().fill(color.color))
                        .accessibilityHidden(true)
                } else {
                    Circle()
                        .fill(color.color)
                        .frame(width: SDSpacing.s, height: SDSpacing.s)
                }
                Text(title)
                    .font(.sd.callout)
                    .foregroundStyle(
                        color == .gray
                            ? DesignSystemAsset.textSecondary.swiftUIColor
                            : DesignSystemAsset.textPrimary.swiftUIColor
                    )
            }
            .padding(.horizontal, SDSpacing.m)
            .padding(.vertical, SDSpacing.s)
            .background(
                Capsule().fill(
                    (isSelected || color == .gray)
                        ? color.color.opacity(SDOpacity.tint)
                        : DesignSystemAsset.surface.swiftUIColor
                )
            )
            .overlay(
                Capsule().stroke(
                    isSelected ? color.color : DesignSystemAsset.border.swiftUIColor,
                    lineWidth: isSelected ? SDSize.borderThick : SDSize.borderThin
                )
            )
            .frame(minHeight: SDSize.touchTarget)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    HStack(spacing: SDSpacing.s) {
        SDCategoryChip("식비", color: .orange, isSelected: true) {}
        SDCategoryChip("카페", color: .brown, isSelected: false) {}
        SDCategoryChip("교통", color: .blue, isSelected: false) {}
        SDCategoryChip("배달", color: .purple, icon: .food, isSelected: true) {}
    }
    .padding()
    .sdScreen()
}
