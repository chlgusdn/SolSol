import ComposableArchitecture
import Domain

/// 앱의 탭. 순서가 탭바 순서다
enum AppTab: Hashable, CaseIterable, Sendable {
    case home
    case statistics
    case budget
    case settings
}

/// 탭 코디네이터가 `AppFeature`에 알리는 탭 바깥의 일 (토스트, 예산 알림 확인)
@CasePathable
enum TabEvent: Equatable, Sendable {
    case transactionSaved(Domain.Transaction, isNew: Bool)
    case budgetSaved
    case dataReset
}
