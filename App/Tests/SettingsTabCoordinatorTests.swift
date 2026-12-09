import CategoryFeature
import ComposableArchitecture
import Domain
import Foundation
import SettingsFeature
import Testing
@testable import SolSol

@MainActor
struct SettingsTabCoordinatorTests {
    @Test func categoryManagement_pushesCategoryList() async {
        let store = TestStore(initialState: SettingsTabCoordinator.State(appVersion: "1.0.0")) {
            SettingsTabCoordinator()
        }

        await store.send(\.root.categoryManagementTapped)
        await store.receive(\.root.delegate.openCategoryManagement) {
            $0.stack.path[id: 0] = .categoryList(CategoryListFeature.State())
        }
    }

    @Test func dataReset_forwardsTabEventToApp() async {
        let store = TestStore(initialState: SettingsTabCoordinator.State(appVersion: "1.0.0")) {
            SettingsTabCoordinator()
        }

        await store.send(\.root.delegate.dataReset)
        await store.receive(\.delegate.dataReset)
    }
}
