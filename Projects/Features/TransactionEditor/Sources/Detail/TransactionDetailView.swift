import Clients
import ComposableArchitecture
import Core
import DesignSystem
import Domain
import SwiftUI

public struct TransactionDetailView: View {
    @Bindable var store: StoreOf<TransactionDetailFeature>

    public init(store: StoreOf<TransactionDetailFeature>) {
        self.store = store
    }

    private var transaction: Transaction { store.transaction }

    public var body: some View {
        ScrollView {
            VStack(spacing: SDSpacing.l) {
                hero
                details
                Button("내역 삭제", role: .destructive) { store.send(.deleteButtonTapped) }
                    .font(.sd.callout)
                    .foregroundStyle(DesignSystemAsset.caution.swiftUIColor)
                    .frame(maxWidth: .infinity, minHeight: SDSize.touchTarget)
                    .disabled(store.isDeleting)
                    .padding(.top, SDSpacing.s)
            }
            .padding(SDSpacing.page)
        }
        .sdScreen()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("거래 상세")
                    .font(.sd.displayBody)
                    .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                    .accessibilityAddTraits(.isHeader)
            }
            ToolbarItem(placement: .primaryAction) {
                Button("수정") { store.send(.editButtonTapped) }
                    .font(.sd.body)
                    .foregroundStyle(DesignSystemAsset.primaryStrong.swiftUIColor)
                    .disabled(store.isDeleting)
            }
        }
        .alert($store.scope(state: \.alert, action: \.alert))
    }

    private var hero: some View {
        VStack(spacing: SDSpacing.m) {
            SDAmountText(transaction.signedAmount, style: .signed, font: .sd.displayTitle)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            SDCategoryChip(
                transaction.category.name,
                color: SDCategoryColor(rawValue: transaction.category.colorKey) ?? .brand,
                icon: SDIcon(key: transaction.category.iconKey),
                isSelected: false
            ) {}
            .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, SDSpacing.xl)
        .sdCard()
        .accessibilityElement(children: .combine)
    }

    private var details: some View {
        VStack(spacing: 0) {
            DetailRow(title: "제목", value: transaction.title)
            Divider().overlay(DesignSystemAsset.border.swiftUIColor)
            DetailRow(title: "날짜", value: transaction.date.dotDateWeekdayFormatted)
            if transaction.type == .expense {
                Divider().overlay(DesignSystemAsset.border.swiftUIColor)
                DetailRow(title: "고정 지출", value: transaction.isFixed ? "매달 반복" : "아니요")
            }
            if !transaction.memo.isEmpty {
                Divider().overlay(DesignSystemAsset.border.swiftUIColor)
                DetailRow(title: "메모", value: transaction.memo, isMultiline: true)
            }
        }
        .sdCard(padding: SDSpacing.l)
    }
}

private struct DetailRow: View {
    let title: String
    let value: String
    var isMultiline = false

    var body: some View {
        // 메모는 전문을 보여야 해서 제목 아래로 줄바꿈한다
        let layout = isMultiline ? AnyLayout(VStackLayout(alignment: .leading, spacing: SDSpacing.xs)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: SDSpacing.m))
        layout {
            Text(title)
                .font(.sd.callout)
                .foregroundStyle(DesignSystemAsset.textSecondary.swiftUIColor)
            if !isMultiline { Spacer(minLength: SDSpacing.m) }
            Text(value)
                .font(.sd.body)
                .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                .multilineTextAlignment(isMultiline ? .leading : .trailing)
                .frame(maxWidth: isMultiline ? .infinity : nil, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, SDSpacing.m)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        TransactionDetailView(
            store: Store(initialState: TransactionDetailFeature.State(transaction: Transaction.previewSamples[0])) {
                TransactionDetailFeature()
            }
        )
    }
}
