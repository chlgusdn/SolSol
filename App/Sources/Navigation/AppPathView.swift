import BudgetFeature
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
            // 키패드가 화면 하단을 쓰므로 탭바를 숨긴다
            TransactionEditorView(store: store)
                .toolbar(.hidden, for: .tabBar)
        case let .transactionList(store):
            TransactionListView(store: store)
        case let .budgetSettings(store):
            BudgetSettingsView(store: store)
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
        }
    }
}
