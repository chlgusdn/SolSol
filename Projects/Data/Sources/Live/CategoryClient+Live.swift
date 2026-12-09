import Clients
import Dependencies
import SQLiteData

extension CategoryClient: @retroactive DependencyKey {
    public static var liveValue: Self {
        @Dependency(\.defaultDatabase) var database
        return .live(database: database)
    }

    static func live(database: any DatabaseWriter) -> Self {
        let dao = CategoryDAO(database: database)
        return Self(
            fetchAll: dao.fetchAll,
            add: dao.add,
            update: dao.update,
            delete: { try await dao.delete(id: $0) },
            observeAll: dao.observeAll
        )
    }
}
