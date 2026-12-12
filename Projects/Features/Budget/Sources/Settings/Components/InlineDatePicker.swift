import Core
import DesignSystem
import Domain
import SwiftUI

/// 날짜 행 아래에 펼치는 달력 — 월 이동 + 날짜를 누르면 바로 반영되고 접힌다
struct InlineDatePicker: View {
    let selection: Date
    let today: Date
    let onSelect: (Date) -> Void
    @State private var month: DateInterval

    init(selection: Date, today: Date, onSelect: @escaping (Date) -> Void) {
        self.selection = selection
        self.today = today
        self.onSelect = onSelect
        self._month = State(initialValue: .month(containing: selection))
    }

    var body: some View {
        VStack(spacing: SDSpacing.s) {
            HStack {
                monthButton(.back, label: "이전 달") { month = month.shiftedMonth(by: -1) }
                Spacer()
                Text(month.start.yearMonthFormatted)
                    .font(.sd.displayBody)
                    .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                Spacer()
                monthButton(.chevronRight, label: "다음 달") { month = month.shiftedMonth(by: 1) }
            }
            SDCalendar(month: month, today: today, selection: selection, selectionStyle: .filled, onSelect: onSelect)
        }
        .padding(.bottom, SDSpacing.m)
    }

    private func monthButton(_ icon: SDIcon, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            icon.image
                .font(.system(size: SDSize.iconS, weight: .semibold))
                .foregroundStyle(DesignSystemAsset.inactive.swiftUIColor)
                .frame(width: SDSize.touchTarget, height: SDSize.touchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
