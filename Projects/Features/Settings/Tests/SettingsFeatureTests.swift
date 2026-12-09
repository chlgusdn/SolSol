import Clients
import ComposableArchitecture
import Foundation
import Testing
@testable import SettingsFeature

@MainActor
struct SettingsFeatureTests {
    @Test func categoryManagementTapped_sendsDelegate() async {
        let store = TestStore(initialState: SettingsFeature.State(appVersion: "1.2.3")) {
            SettingsFeature()
        }

        await store.send(.categoryManagementTapped)
        await store.receive(\.delegate.openCategoryManagement)
    }

    @Test func resetData_confirmRunsResetAndNotifiesDelegate() async {
        let resetCalled = LockIsolated(false)
        let store = TestStore(initialState: SettingsFeature.State()) {
            SettingsFeature()
        } withDependencies: {
            $0.settingsClient.resetAllData = { resetCalled.setValue(true) }
        }

        await store.send(.resetDataButtonTapped) {
            $0.alert = .confirmResetData
        }
        await store.send(.alert(.presented(.confirmReset))) {
            $0.alert = nil
            $0.isResetting = true
        }
        await store.receive(\.resetFinished) {
            $0.isResetting = false
        }
        await store.receive(\.delegate.dataReset)
        #expect(resetCalled.value)
    }

    @Test func resetData_cancelDoesNotReset() async {
        let store = TestStore(initialState: SettingsFeature.State()) {
            SettingsFeature()
        }

        await store.send(.resetDataButtonTapped) {
            $0.alert = .confirmResetData
        }
        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
    }

    @Test func resetData_failureShowsErrorAndDoesNotNotifyDelegate() async {
        struct Failure: LocalizedError {
            var errorDescription: String? { "디스크 오류" }
        }
        var state = SettingsFeature.State()
        state.alert = .confirmResetData
        let store = TestStore(initialState: state) {
            SettingsFeature()
        } withDependencies: {
            $0.settingsClient.resetAllData = { throw Failure() }
        }

        await store.send(.alert(.presented(.confirmReset))) {
            $0.alert = nil
            $0.isResetting = true
        }
        await store.receive(\.resetFailed) {
            $0.isResetting = false
            $0.errorMessage = "디스크 오류"
        }
    }
}
