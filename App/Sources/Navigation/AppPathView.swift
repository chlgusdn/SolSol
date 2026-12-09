import BudgetFeature
import CategoryFeature
import ComposableArchitecture
import SwiftUI
import TransactionEditorFeature
import TransactionListFeature

/// `AppPath` 화면 연결 — 네 탭의 `NavigationStack`이 함께 쓴다
struct AppPathView: View {
    let store: StoreOf<AppPath>

    var body: some View {
        switch store.case {
        case let .transactionEditor(store):
            // 입력 화면은 탭 바를 숨긴 push로 연다 (PRD 3.1) — 탭 재탭으로 작성 중인 내용이 사라지지 않는다
            TransactionEditorView(store: store)
                .toolbar(.hidden, for: .tabBar)
        case let .transactionDetail(store):
            TransactionDetailView(store: store)
        case let .transactionList(store):
            TransactionListView(store: store)
        case let .budgetSettings(store):
            BudgetSettingsView(store: store)
                .toolbar(.hidden, for: .tabBar)
        case let .budgetAmountEntry(store):
            AmountEntryView(store: store)
                .toolbar(.hidden, for: .tabBar)
        case let .categoryList(store):
            CategoryListView(store: store)
        case let .categoryForm(store):
            CategoryFormView(store: store)
                .toolbar(.hidden, for: .tabBar)
        case let .comingSoon(store):
            ComingSoonView(store: store)
        }
    }
}

/// 탭 하나의 `NavigationStack` — 루트 화면 위에 `AppPathStack`을 쌓는다
struct AppPathNavigationStack<Root: View>: View {
    @Bindable var store: StoreOf<AppPathStack>
    @ViewBuilder let root: () -> Root

    var body: some View {
        NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
            root()
        } destination: { store in
            AppPathView(store: store)
                // 앞 화면 제목이 없어 뒤로가기에 영문 "Back"이 붙는다 — 화살표만 보인다
                .toolbarRole(.editor)
        }
    }
}
