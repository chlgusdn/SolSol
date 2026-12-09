import Clients
import ComposableArchitecture
import Core
import DesignSystem
import Domain
import SwiftUI

public struct TransactionEditorView: View {
    @Bindable var store: StoreOf<TransactionEditorFeature>
    @State private var keyTapCount = 0
    @FocusState private var focusedField: TransactionEditorFeature.State.Field?

    public init(store: StoreOf<TransactionEditorFeature>) {
        self.store = store
    }

    public var body: some View {
        VStack(spacing: 0) {
            AmountHeader(amount: store.amount, type: store.type, shakeCount: store.shakeCount)
                // 금액을 누르면 키보드·달력을 닫고 키패드를 연다
                .onTapGesture { store.send(.amountTapped) }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("눌러서 금액을 바꿔요")

            ScrollView {
                VStack(spacing: SDSpacing.m) {
                    if store.type == .expense {
                        CategoryChips(
                            categories: store.availableCategories,
                            selectedID: store.categoryID,
                            onSelect: { store.send(.categoryTapped($0)) },
                            onAdd: { store.send(.addCategoryButtonTapped) }
                        )
                    }
                    InputFieldsCard(
                        title: $store.title,
                        memo: $store.memo,
                        date: store.date,
                        isCalendarExpanded: store.panel == .calendar,
                        onDateTap: { store.send(.dateRowTapped) },
                        onDateSelect: { store.send(.dateSelected($0)) },
                        focusedField: $focusedField
                    )
                    if store.type == .expense {
                        FixedExpenseCheckbox(isOn: store.isFixed) {
                            store.send(.fixedToggled)
                        }
                    }
                }
                .padding(SDSpacing.page)
                // 입력 칸·버튼이 아닌 빈 곳을 누르면 키보드를 내린다
                .background {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { store.send(.backgroundTapped) }
                }
            }
            .scrollDismissesKeyboard(.interactively)

            if store.panel == .keypad {
                SDKeypad { key in
                    keyTapCount += 1
                    store.send(.keypadTapped(key.amountKey))
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.sd.standard, value: store.panel)
        .bind($store.focusedField, to: $focusedField)
        .sdScreen()
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(DesignSystemAsset.surfaceDark.swiftUIColor, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .sdDiscardableBack(hasChanges: store.hasChanges, tint: DesignSystemAsset.onPrimary.swiftUIColor) {
            store.send(.backButtonTapped)
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                TypeToggle(type: store.type) { store.send(.typeChanged($0)) }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    store.send(.saveButtonTapped)
                } label: {
                    SDIcon.check.image
                        .font(.system(size: SDSize.iconM, weight: .bold))
                        .foregroundStyle(DesignSystemAsset.onPrimary.swiftUIColor)
                }
                .disabled(!store.canSave)
                .opacity(store.canSave ? 1 : SDOpacity.disabled)
                .accessibilityLabel("저장")
            }
        }
        .sdToast($store.toast)
        .alert($store.scope(state: \.alert, action: \.alert))
        .sensoryFeedback(.impact(weight: .light), trigger: keyTapCount)
        .sensoryFeedback(.error, trigger: store.shakeCount)
        .sensoryFeedback(.success, trigger: store.isSaved) { old, new in !old && new }
        .onAppear { store.send(.onAppear) }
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

#Preview("새 지출") {
    NavigationStack {
        TransactionEditorView(
            store: Store(initialState: TransactionEditorFeature.State(date: .now)) {
                TransactionEditorFeature()
            }
        )
    }
}

#Preview("수정") {
    NavigationStack {
        TransactionEditorView(
            store: Store(initialState: TransactionEditorFeature.State(transaction: Transaction.previewSamples[0])) {
                TransactionEditorFeature()
            }
        )
    }
}
