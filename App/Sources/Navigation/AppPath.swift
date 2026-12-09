import BudgetFeature
import ComposableArchitecture
import TransactionEditorFeature
import TransactionListFeature

/// 탭 안에서 push하는 화면. 같은 화면을 여러 탭에서 쌓으므로 탭마다 따로 두지 않는다
@Reducer
enum AppPath {
    case transactionEditor(TransactionEditorFeature)
    case transactionList(TransactionListFeature)
    case budgetSettings(BudgetSettingsFeature)
    case comingSoon(ComingSoonFeature)
}

extension AppPath.State: Equatable {}
