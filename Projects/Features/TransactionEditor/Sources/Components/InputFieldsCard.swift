import Core
import DesignSystem
import Domain
import SwiftUI

/// 제목·메모·날짜 입력 카드 — 날짜 행을 누르면 아래로 달력이 펼쳐진다
struct InputFieldsCard: View {
    typealias Field = TransactionEditorFeature.State.Field

    @Binding var title: String
    @Binding var memo: String
    let date: Date
    let isCalendarExpanded: Bool
    let onDateTap: () -> Void
    let onDateSelect: @MainActor (Date) -> Void
    var focusedField: FocusState<Field?>.Binding

    var body: some View {
        VStack(spacing: 0) {
            InputRow(icon: .tag) {
                TextField("제목을 입력해요", text: $title)
                    .font(.sd.body)
                    .focused(focusedField, equals: .title)
                    .submitLabel(.next)
                    .onSubmit { focusedField.wrappedValue = .memo }
            }
            Divider().overlay(DesignSystemAsset.border.swiftUIColor)
            InputRow(icon: .clock) {
                TextField("메모를 남겨보아요 (선택)", text: $memo)
                    .font(.sd.callout)
                    .focused(focusedField, equals: .memo)
                    .submitLabel(.done)
                    .onSubmit { focusedField.wrappedValue = nil }
                Text("\(memo.count)/\(Transaction.memoLimit)")
                    .font(.sd.caption)
                    .foregroundStyle(DesignSystemAsset.textSecondary.swiftUIColor)
                    .accessibilityLabel("메모 \(memo.count)자, 최대 \(Transaction.memoLimit)자")
            }
            Divider().overlay(DesignSystemAsset.border.swiftUIColor)
            Button(action: onDateTap) {
                InputRow(icon: .calendar) {
                    Text(date.dotDateWeekdayFormatted)
                        .font(.sd.callout)
                        .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                    Spacer()
                    SDIcon.chevronRight.image
                        .font(.system(size: SDSize.iconS - SDSpacing.xs, weight: .semibold))
                        .foregroundStyle(DesignSystemAsset.inactive.swiftUIColor)
                        .rotationEffect(.degrees(isCalendarExpanded ? 90 : 0))
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("날짜, \(date.monthDayWeekdayFormatted)")
            .accessibilityHint(isCalendarExpanded ? "눌러서 달력을 접어요" : "눌러서 달력을 펼쳐요")

            if isCalendarExpanded {
                DatePicker(
                    "날짜",
                    selection: Binding(get: { date }, set: { onDateSelect($0) }),
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .environment(\.locale, Locale(identifier: "ko_KR"))
                .tint(DesignSystemAsset.primaryStrong.swiftUIColor)
                .padding(.bottom, SDSpacing.s)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, SDSpacing.l)
        .background(
            RoundedRectangle(cornerRadius: SDRadius.m)
                .fill(DesignSystemAsset.surface.swiftUIColor)
        )
    }
}
