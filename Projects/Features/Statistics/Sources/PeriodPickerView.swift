import ComposableArchitecture
import Core
import Domain
import DesignSystem
import SwiftUI

struct PeriodPickerView: View {
    let store: StoreOf<PeriodPickerFeature>

    var body: some View {
        VStack(alignment: .leading, spacing: SDSpacing.l) {
            Text("기간 직접 선택")
                .font(.sd.title)
                .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                .accessibilityAddTraits(.isHeader)

            HStack {
                monthButton(.back, label: "이전 달", enabled: true) { store.send(.previousMonthButtonTapped) }
                Spacer()
                Text(store.displayedMonth.start.yearMonthFormatted)
                    .font(.sd.displayBody)
                    .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                Spacer()
                monthButton(.chevronRight, label: "다음 달", enabled: store.canMoveToNextMonth) {
                    store.send(.nextMonthButtonTapped)
                }
            }

            SDCalendar(
                month: store.displayedMonth,
                today: store.today,
                selection: store.start,
                range: store.range,
                isEnabled: { $0 <= store.today },
                onSelect: { store.send(.dayTapped($0)) }
            )

            Text(hint)
                .font(.sd.caption)
                .foregroundStyle(store.isTooLong ? DesignSystemAsset.caution.swiftUIColor : DesignSystemAsset.textSecondary.swiftUIColor)
                .frame(maxWidth: .infinity)

            Button("이 기간으로 볼게요") { store.send(.confirmButtonTapped) }
                .buttonStyle(.sdPrimary)
                .disabled(!store.canConfirm)
        }
    }

    private var hint: String {
        guard let end = store.end, let days = store.dayCount else { return "종료일을 골라요 · 같은 날을 누르면 하루만 봐요" }
        if store.isTooLong { return "최대 \(StatisticsCalculator.maxPeriodDays)일까지 볼 수 있어요 · 지금 \(days)일" }
        return "\(store.start.dotDateFormatted) ~ \(end.dotDateFormatted) · \(days)일"
    }

    private func monthButton(_ icon: SDIcon, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            icon.image
                .font(.system(size: SDSize.iconS, weight: .semibold))
                .foregroundStyle(DesignSystemAsset.textSecondary.swiftUIColor)
                .frame(width: SDSize.touchTarget, height: SDSize.touchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(enabled ? 1 : 0)
        .disabled(!enabled)
        .accessibilityLabel(label)
        .accessibilityHidden(!enabled)
    }
}
