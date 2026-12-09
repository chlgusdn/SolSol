import Domain
import Foundation
import SQLiteData
import Testing
@testable import Data

struct MigrationTests {
    @Test func latest_seedsDefaultCategoriesAndUncategorized_matchingDomain() async throws {
        let dao = CategoryDAO(database: try TestDatabase.make())
        let expected = TransactionCategory.Default.all + [TransactionCategory.Default.uncategorized]
        #expect(try await dao.fetchAll().sorted { $0.id.uuidString < $1.id.uuidString }
            == expected.sorted { $0.id.uuidString < $1.id.uuidString })
    }

    @Test func v3ToV4_addsUncategorized_movesColorsToNewPalette_keepsAllRows() async throws {
        let database = try DatabaseQueue()
        try makeMigrator().migrate(database, upTo: MigrationID.v3)
        try await database.write { db in
            // 사용자가 카페 색을 바꿨고(amber → purple), 옛 팔레트 키로 사용자 카테고리 4개를 만들었다
            try db.execute(sql: """
                UPDATE "categoryRecords" SET "colorKey" = 'purple' WHERE "id" = '00000000-0000-0000-0000-000000000202'
                """)
            try db.execute(sql: """
                INSERT INTO "categoryRecords" ("id", "type", "name", "colorKey", "iconKey", "isDefault", "sortOrder") VALUES
                    ('00000000-0000-0000-0000-0000000000a1', 'expense', '배달', 'red', 'food', 0, 7),
                    ('00000000-0000-0000-0000-0000000000a2', 'expense', '간식', 'amber', 'cafe', 0, 8),
                    ('00000000-0000-0000-0000-0000000000a3', 'expense', '운동', 'green', 'leisure', 0, 9),
                    ('00000000-0000-0000-0000-0000000000a4', 'expense', 'OTT', 'brand', 'repeat', 0, 10)
                """)
            try db.execute(sql: """
                INSERT INTO "transactionRecords" ("id", "type", "amount", "categoryID", "title", "memo", "date", "isFixed") VALUES
                    ('00000000-0000-0000-0000-00000000000a', 'expense', 12000, '00000000-0000-0000-0000-0000000000a1', '치킨', '', '2026-03-02 03:00:00.000', 0),
                    ('00000000-0000-0000-0000-00000000000b', 'income', 3000000, '00000000-0000-0000-0000-000000000100', '월급', '', '2026-03-05 03:00:00.000', 0)
                """)
            try db.execute(sql: """
                INSERT INTO "budgetRecords" ("id", "amount", "startDate", "dueDate", "warnAmount", "dangerAmount")
                VALUES (1, 1000000, '2026-09-01 00:00:00.000', '2026-09-30 00:00:00.000', 700000, 900000)
                """)
        }

        try migrate(database)

        let categories = try await CategoryDAO(database: database).fetchAll()
        let colors = Dictionary(uniqueKeysWithValues: categories.map { ($0.name, $0.colorKey) })
        #expect(colors == [
            "수입": "brand",
            "식비": "orange", "카페": "purple", "교통": "blue", "쇼핑": "purple", "레저": "teal", "구독": "indigo",
            "배달": "orange", "간식": "brown", "운동": "teal", "OTT": "teal",
            "미분류": "gray"
        ])
        #expect(categories.contains(TransactionCategory.Default.uncategorized))

        let all = DateInterval(start: .distantPast, end: .distantFuture)
        let transactions = try await TransactionDAO(database: database).fetch(all)
        #expect(transactions.map(\.title).sorted() == ["월급", "치킨"])
        #expect(transactions.first { $0.title == "치킨" }?.category.colorKey == "orange")
        #expect(try await BudgetDAO(database: database).fetch()?.amount == 1_000_000)
    }

    @Test func v3ToV4_appliedTwice_keepsSingleUncategorized_andSameColors() async throws {
        let database = try DatabaseQueue()
        try makeMigrator().migrate(database, upTo: MigrationID.v3)
        try await database.write { db in
            try db.execute(sql: """
                INSERT INTO "categoryRecords" ("id", "type", "name", "colorKey", "iconKey", "isDefault", "sortOrder")
                VALUES ('00000000-0000-0000-0000-0000000000a1', 'expense', '배달', 'red', 'food', 0, 7)
                """)
        }

        try migrate(database)
        let dao = CategoryDAO(database: database)
        let once = try await dao.fetchAll()

        // 앱을 다시 켜 마이그레이터가 또 돌거나, v4 본문이 한 번 더 실행돼도 결과가 같아야 한다
        try migrate(database)
        try await database.write { db in try migrateV4(db) }
        let twice = try await dao.fetchAll()

        #expect(twice.filter { $0.name == "미분류" }.count == 1)
        #expect(twice.sorted { $0.id.uuidString < $1.id.uuidString } == once.sorted { $0.id.uuidString < $1.id.uuidString })
        #expect(twice.first { $0.name == "배달" }?.colorKey == "orange")
    }

    @Test func v1ToV2_movesTransactionsToCategoriesAndTitles() async throws {
        let database = try DatabaseQueue()
        try makeMigrator().migrate(database, upTo: MigrationID.v1)
        try await database.write { db in
            try db.execute(sql: """
                INSERT INTO "transactionRecords" ("id", "type", "amount", "category", "memo", "date") VALUES
                    ('00000000-0000-0000-0000-00000000000a', 'expense', 12000, 'food', '점심', '2026-03-02 03:00:00.000'),
                    ('00000000-0000-0000-0000-00000000000b', 'expense', 3000, 'living', '', '2026-03-03 03:00:00.000'),
                    ('00000000-0000-0000-0000-00000000000c', 'expense', 1000, 'etc', '', '2026-03-04 03:00:00.000'),
                    ('00000000-0000-0000-0000-00000000000d', 'income', 3000000, 'salary', '월급', '2026-03-05 03:00:00.000')
                """)
        }

        try migrate(database)

        let month = DateInterval(start: .distantPast, end: .distantFuture)
        let transactions = try await TransactionDAO(database: database).fetch(month)
        let byID = Dictionary(uniqueKeysWithValues: transactions.map { ($0.id.uuidString.lowercased().suffix(1), $0) })

        #expect(transactions.count == 4)
        #expect(byID["a"]?.category == .Default.food)
        #expect(byID["a"]?.title == "점심")
        #expect(byID["a"]?.memo == "")
        #expect(byID["b"]?.category.name == "생활")
        #expect(byID["b"]?.title == "지출")
        #expect(byID["c"]?.category.name == "기타")
        #expect(byID["d"]?.category == .Default.income)
        #expect(byID["d"]?.title == "월급")
        #expect(transactions.allSatisfy { !$0.isFixed })

        // 쓰이지 않은 v1 카테고리(health)는 만들지 않는다
        let categories = try await CategoryDAO(database: database).fetchAll()
        #expect(!categories.contains { $0.name == "의료/건강" })
    }

    @Test func v2ToV3_keepsBudget_withNoNotifiedStatus() async throws {
        let database = try DatabaseQueue()
        try makeMigrator().migrate(database, upTo: MigrationID.v2)
        try await database.write { db in
            try db.execute(sql: """
                INSERT INTO "budgetRecords" ("id", "amount", "startDate", "dueDate", "warnAmount", "dangerAmount")
                VALUES (1, 1000000, '2026-09-01 00:00:00.000', '2026-09-30 00:00:00.000', 700000, 900000)
                """)
        }

        try migrate(database)

        let dao = BudgetDAO(database: database)
        #expect(try await dao.fetch()?.amount == 1_000_000)
        #expect(try await dao.notifiedStatus() == nil)
        #expect(try await dao.latestResult() == nil)
    }
}
