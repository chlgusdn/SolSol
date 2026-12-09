import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

/// 예산 금액 입력 화면 — 금액 + 키패드 + "확인"
public struct AmountEntryView: View {
    @Bindable var store: StoreOf<AmountEntryFeature>
    @State private var keyTapCount = 0

    public init(store: StoreOf<AmountEntryFeature>) {
        self.store = store
    }

    public var body: some View {
        VStack(spacing: SDSpacing.l) {
            Spacer(minLength: SDSpacing.xl)
            HStack(alignment: .firstTextBaseline, spacing: SDSpacing.xs) {
                Text(store.amount.formatted())
                    .font(.sd.displayTitle)
                    .contentTransition(.numericText(value: Double(store.amount)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("원").font(.sd.displayBody)
            }
            .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
            .sdShake(trigger: store.shakeCount)
            .animation(.sd.quick, value: store.amount)
            .accessibilityElement(children: .combine)
            .padding(.horizontal, SDSpacing.page)
            Spacer(minLength: SDSpacing.xl)

            SDKeypad { key in
                keyTapCount += 1
                store.send(.keypadTapped(key.amountKey))
            }

            Button("확인") { store.send(.confirmButtonTapped) }
                .buttonStyle(.sdPrimary)
                .disabled(!store.canConfirm)
                .padding(.horizontal, SDSpacing.page)
                .padding(.bottom, SDSpacing.s)
        }
        .sdScreen()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(store.field.title)
                    .font(.sd.displayBody)
                    .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .sdDiscardableBack(hasChanges: store.hasChanges) { store.send(.backButtonTapped) }
        .alert($store.scope(state: \.alert, action: \.alert))
        .sensoryFeedback(.impact(weight: .light), trigger: keyTapCount)
        .sensoryFeedback(.error, trigger: store.shakeCount)
    }
}

extension BudgetSettingsFeature.AmountField {
    var title: String {
        switch self {
        case .budget: "예산 금액"
        case .danger: "위험 알림 금액"
        case .warning: "경고 알림 금액"
        }
    }
}

private extension SDKeypad.Key {
    var amountKey: AmountInput.Key {
        switch self {
        case let .digit(digit): .digit(digit)
        case .doubleZero: .doubleZero
        case .delete: .delete
        }
    }
}

#Preview {
    NavigationStack {
        AmountEntryView(
            store: Store(initialState: AmountEntryFeature.State(field: .budget, amount: 500_000)) {
                AmountEntryFeature()
            }
        )
    }
}
