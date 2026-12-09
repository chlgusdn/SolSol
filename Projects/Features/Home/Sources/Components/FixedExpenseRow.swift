import DesignSystem
import SwiftUI

/// "고정 지출 관리 ›" 한 줄 카드 — 통계·예산이 탭으로 옮겨 간 뒤 홈에 남은 바로가기
struct FixedExpenseRow: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: SDSpacing.m) {
                SDIcon.repeat.image
                    .font(.system(size: SDSize.iconS, weight: .semibold))
                    .foregroundStyle(DesignSystemAsset.primary.swiftUIColor)
                    .frame(width: SDSpacing.xxxl, height: SDSpacing.xxxl)
                    .background(
                        RoundedRectangle(cornerRadius: SDRadius.s)
                            .fill(DesignSystemAsset.primary.swiftUIColor.opacity(SDOpacity.tint))
                    )
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: SDSpacing.xxs) {
                    Text("고정 지출 관리")
                        .font(.sd.body)
                        .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                    Text("매달 빠져나가는 돈")
                        .font(.sd.footnote)
                        .foregroundStyle(DesignSystemAsset.textSecondary.swiftUIColor)
                }
                Spacer(minLength: SDSpacing.s)
                SDIcon.chevronRight.image
                    .font(.system(size: SDSize.iconS - SDSpacing.xs, weight: .semibold))
                    .foregroundStyle(DesignSystemAsset.textTertiary.swiftUIColor)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: SDSize.touchTarget)
            .sdCard(padding: SDSpacing.m)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    FixedExpenseRow {}
        .padding(SDSpacing.page)
        .sdScreen()
}
