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

    /// TST-02 대용량 경계 — 사용자 카테고리 300개(옛 팔레트 키 포함), 거래 10만 건, 지난 예산 결과 120건인 v3 DB를 v4로 올린다
    @Test func v3ToV4_largeData_keepsEveryRow_andMovesEveryOldColor() async throws {
        let customCount = 300
        let transactionCount = 100_000
        let resultCount = 120
        let database = try DatabaseQueue()
        try makeMigrator().migrate(database, upTo: MigrationID.v3)
        try await database.write { db in
            try db.execute(sql: """
                WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < \(customCount))
                INSERT INTO "categoryRecords" ("id", "type", "name", "colorKey", "iconKey", "isDefault", "sortOrder")
                SELECT printf('00000000-0000-0000-0001-%012d', i), 'expense', 'C' || i,
                       CASE i % 5 WHEN 0 THEN 'red' WHEN 1 THEN 'amber' WHEN 2 THEN 'green' WHEN 3 THEN 'brand' ELSE 'blue' END,
                       'tag', 0, 6 + i
                FROM n
                """)
            try db.execute(sql: """
                WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < \(transactionCount))
                INSERT INTO "transactionRecords" ("id", "type", "amount", "categoryID", "title", "memo", "date", "isFixed")
                SELECT printf('00000000-0000-0000-0002-%012d', i), 'expense', 1000 + i % 50000,
                       printf('00000000-0000-0000-0001-%012d', 1 + i % \(customCount)), 'T' || i, '',
                       '2026-03-02 03:00:00.000', 0
                FROM n
                """)
            try db.execute(sql: """
                WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < \(resultCount))
                INSERT INTO "budgetResults" ("id", "amount", "spent", "startDate", "dueDate", "closedAt")
                SELECT printf('00000000-0000-0000-0003-%012d', i), 1000000, 900000,
                       '2016-01-01 00:00:00.000', '2016-01-31 00:00:00.000', '2016-02-01 00:00:00.000'
                FROM n
                """)
        }
        let before = try await database.read { db in
            try (
                Int.fetchOne(db, sql: #"SELECT count(*) FROM "transactionRecords""#),
                Int.fetchOne(db, sql: #"SELECT sum("amount") FROM "transactionRecords""#),
                Int.fetchOne(db, sql: #"SELECT count(*) FROM "budgetResults""#)
            )
        }

        try migrate(database)

        try await database.read { db in
            #expect(try Int.fetchOne(db, sql: #"SELECT count(*) FROM "transactionRecords""#) == before.0)
            #expect(try Int.fetchOne(db, sql: #"SELECT sum("amount") FROM "transactionRecords""#) == before.1)
            #expect(try Int.fetchOne(db, sql: #"SELECT count(*) FROM "budgetResults""#) == before.2)
            #expect(try Int.fetchOne(db, sql: #"SELECT count(*) FROM "categoryRecords" WHERE "isDefault" = 0"#) == customCount)
            #expect(try Int.fetchOne(db, sql: #"SELECT count(*) FROM "categoryRecords" WHERE "name" = '미분류'"#) == 1)
            #expect(try Int.fetchOne(db, sql: """
                SELECT count(*) FROM "categoryRecords"
                WHERE "type" = 'expense' AND "colorKey" IN ('red', 'amber', 'green', 'brand')
                """) == 0)
            var colors: [String: Int] = [:]
            for key in ["orange", "brown", "teal", "blue"] {
                colors[key] = try Int.fetchOne(
                    db, sql: #"SELECT count(*) FROM "categoryRecords" WHERE "isDefault" = 0 AND "colorKey" = ?"#, arguments: [key]
                )
            }
            // red → orange, amber → brown, green·brand → teal, blue는 그대로
            #expect(colors == ["orange": 60, "brown": 60, "teal": 120, "blue": 60])
            #expect(try Int.fetchOne(db, sql: """
                SELECT count(*) FROM "transactionRecords" t
                LEFT JOIN "categoryRecords" c ON c."id" = t."categoryID" WHERE c."id" IS NULL
                """) == 0)
        }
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
