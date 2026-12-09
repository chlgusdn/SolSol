import Clients
import ComposableArchitecture
import Foundation

/// 설정 — 카테고리 관리 진입, 데이터 초기화, 앱 버전 (1단계: 알림 섹션 제외)
@Reducer
public struct SettingsFeature {
    @ObservableState
    public struct State: Equatable {
        public var appVersion: String
        public var isResetting = false
        public var errorMessage: String?
        @Presents public var alert: AlertState<Action.Alert>?

        public init(appVersion: String = "1.0.0") {
            self.appVersion = appVersion
        }
    }

    public enum Action: Equatable {
        case categoryManagementTapped
        case resetDataButtonTapped
        case resetFinished
        case resetFailed(String)
        case alert(PresentationAction<Alert>)
        case delegate(Delegate)

        @CasePathable
        public enum Alert: Equatable, Sendable {
            case confirmReset
        }

        @CasePathable
        public enum Delegate: Equatable, Sendable {
            case openCategoryManagement
            case dataReset
        }
    }

    @Dependency(\.settingsClient) var settingsClient

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .categoryManagementTapped:
                guard !state.isResetting else { return .none }
                return .send(.delegate(.openCategoryManagement))

            case .resetDataButtonTapped:
                guard !state.isResetting else { return .none }
                state.errorMessage = nil
                state.alert = .confirmResetData
                return .none

            case .alert(.presented(.confirmReset)):
                guard !state.isResetting else { return .none }
                state.isResetting = true
                state.errorMessage = nil
                return .run { [settingsClient] send in
                    try await settingsClient.resetAllData()
                    await send(.resetFinished)
                } catch: { error, send in
                    await send(.resetFailed(error.localizedDescription))
                }

            case .resetFinished:
                state.isResetting = false
                return .send(.delegate(.dataReset))

            case let .resetFailed(message):
                state.isResetting = false
                state.errorMessage = message
                return .none

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}

extension AlertState where Action == SettingsFeature.Action.Alert {
    /// ADR 22.14 — 빨간 파괴적 확인창 1회로 삭제 범위와 되돌릴 수 없음을 알린다
    public static let confirmResetData = AlertState {
        TextState("데이터를 초기화할까요?")
    } actions: {
        ButtonState(role: .destructive, action: .confirmReset) { TextState("초기화하기") }
        ButtonState(role: .cancel) { TextState("취소") }
    } message: {
        TextState("거래·예산·지난 예산 결과·고정 지출·직접 만든 카테고리가 모두 삭제되고 기본 카테고리는 원래대로 돌아가요. 되돌릴 수 없어요.")
    }
}
