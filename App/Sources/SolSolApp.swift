import ComposableArchitecture
import Data
import Domain
import SwiftUI

@main
struct SolSolApp: App {
    @MainActor static let store = Store(
        initialState: {
            @Dependency(\.date.now) var now
            let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
            return AppFeature.State(today: now, appVersion: appVersion)
        }()
    ) {
        AppFeature()
    }

    init() {
        if !isTesting {
            prepareDependencies {
                $0.bootstrapLive(database: try! appDatabase())
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            if !isTesting {
                AppView(store: Self.store)
            }
        }
    }
}
