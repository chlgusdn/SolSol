import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

/// 예산 금액 입력 화면 — 다크 헤더 + 금액 + 빠른 추가 칩(+10만/+50만/+100만) + 키패드 + "확인"
public struct AmountEntryView: View {
    @Bindable var store: StoreOf<AmountEntryFeature>
    @State private var keyTapCount = 0

    private static let quickAdds: [(title: String, delta: Int)] = [
        ("+10만", 100_000),
        ("+50만", 500_000),
        ("+100만", 1_000_000)
    ]

    public init(store: StoreOf<AmountEntryFeature>) {
        self.store = store
    }

    public var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: SDSpacing.m) {
                HStack(alignment: .firstTextBaseline, spacing: SDSpacing.xs) {
                    Text(store.amount.formatted())
                        .font(.sd.displayHero)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(store.amount)))
                        .lineLimit(1)
                        .minimumScaleFactor(0.45)
                    Text("원").font(.sd.displayBody)
                }
                .foregroundStyle(DesignSystemAsset.onPrimary.swiftUIColor)
                .sdShake(trigger: store.shakeCount)
                .animation(.sd.quick, value: store.amount)
                .accessibilityElement(children: .combine)
                .padding(.horizontal, SDSpacing.page)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, SDSpacing.xxxl)
            .background(DesignSystemAsset.surfaceDark.swiftUIColor)

            VStack(spacing: SDSpacing.l) {
                HStack(spacing: SDSpacing.s) {
                    ForEach(Self.quickAdds, id: \.delta) { item in
                        Button(item.title) {
                            keyTapCount += 1
                            store.send(.quickAddTapped(item.delta))
                        }
                        .font(.sd.callout)
                        .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                        .frame(maxWidth: .infinity, minHeight: SDSize.touchTarget)
                        .background(Capsule().fill(DesignSystemAsset.surface.swiftUIColor))
                        .overlay(Capsule().stroke(DesignSystemAsset.border.swiftUIColor, lineWidth: SDSize.borderThin))
                        .contentShape(Capsule())
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, SDSpacing.page)
                .padding(.top, SDSpacing.l)

                Spacer(minLength: SDSpacing.m)

                VStack(spacing: SDSpacing.m) {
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
                .background(DesignSystemAsset.surface.swiftUIColor.ignoresSafeArea(edges: .bottom))
            }
        }
        .sdScreen()
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(DesignSystemAsset.surfaceDark.swiftUIColor, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(store.field.title)
                    .font(.sd.displayBody)
                    .foregroundStyle(DesignSystemAsset.onPrimary.swiftUIColor)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .sdDiscardableBack(hasChanges: store.hasChanges, tint: DesignSystemAsset.onPrimary.swiftUIColor) {
            store.send(.backButtonTapped)
        }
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
