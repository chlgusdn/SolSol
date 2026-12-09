import DesignSystem
import SwiftUI

/// 통계 기간 칩 — 최근 7·14·30일 + 직접 선택. 화면 위에 늘 보인다
struct PeriodChips: View {
    let selection: StatisticsFeature.Preset?
    let onPreset: (StatisticsFeature.Preset) -> Void
    let onCustom: () -> Void

    var body: some View {
        HStack(spacing: SDSpacing.xs) {
            ForEach(StatisticsFeature.Preset.allCases, id: \.self) { preset in
                chip(preset.title, isSelected: selection == preset) { onPreset(preset) }
            }
            chip("직접 선택", isSelected: selection == nil, action: onCustom)
        }
    }

    private func chip(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.sd.callout)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(isSelected ? DesignSystemAsset.onPrimary.swiftUIColor : DesignSystemAsset.textPrimary.swiftUIColor)
                .padding(.horizontal, SDSpacing.s)
                .frame(maxWidth: .infinity, minHeight: SDSize.touchTarget)
                .background(
                    Capsule().fill(isSelected ? DesignSystemAsset.primaryStrong.swiftUIColor : DesignSystemAsset.background.swiftUIColor)
                )
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    VStack(spacing: SDSpacing.l) {
        PeriodChips(selection: .last7, onPreset: { _ in }, onCustom: {})
        PeriodChips(selection: nil, onPreset: { _ in }, onCustom: {})
    }
    .padding()
}
