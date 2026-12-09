import Domain
import Foundation
import SQLiteData
import Testing
@testable import Data

struct CategoryDAOTests {
    @Test func add_appendsAtEndOfSameType() async throws {
        let dao = CategoryDAO(database: try TestDatabase.make())
        let delivery = TransactionCategory(id: UUID(), type: .expense, name: "배달", colorKey: "purple", sortOrder: 0)

        try await dao.add(delivery)

        let expenses = try await dao.fetchAll().filter { $0.type == .expense && !$0.isSystem }
        #expect(expenses.last?.id == delivery.id)
        #expect(expenses.last?.sortOrder == TransactionCategory.Default.expenses.count + 1)
        #expect(expenses.last?.isDefault == false)
    }

    @Test func add_nameAcceptedByDomainValidation_isAcceptedByDatabase() async throws {
        let dao = CategoryDAO(database: try TestDatabase.make())
        for raw in ["🇰🇷🇰🇷🇰🇷🇰🇷", "12345678", "배달".decomposedStringWithCanonicalMapping] {
            let name = try #require(TransactionCategory.validatedName(raw))
            try await dao.add(TransactionCategory(id: UUID(), type: .expense, name: name, colorKey: "orange", sortOrder: 0))
        }
    }

    /// 카테고리 추가 화면 카운터(CategoryFormFeatureTests.nameCounter_countsUnicodeScalarsLikeDatabase)와 같은 문자열로 DB 판정을 고정한다
    @Test func add_scalarCountMatchesFormCounter() async throws {
        let dao = CategoryDAO(database: try TestDatabase.make())
        let nfd가 = "\u{1100}\u{1161}"
        let accepted = [
            "🇰🇷🇰🇷🇰🇷🇰🇷", "👨‍👩‍👧", "👨‍👩‍👧가나다",
            String(repeating: nfd가, count: 4), "👍🏽👍🏽👍🏽👍🏽", "  가나다라마바사아  "
        ]
        let rejected = [
            "🇰🇷🇰🇷🇰🇷🇰🇷🇰🇷", "👨‍👩‍👧가나다라",
            String(repeating: nfd가, count: 5), "👍🏽👍🏽👍🏽👍🏽가", " 가나다라마바사아자 "
        ]
        // 폼과 같은 경로: validatedName(자르기 + 스칼라 수 검사) → DAO
        for name in accepted {
            let saved = try #require(TransactionCategory.validatedName(name), "\(name)")
            let id = UUID()
            try await dao.add(TransactionCategory(id: id, type: .expense, name: saved, colorKey: "orange", sortOrder: 0))
            let stored = try #require(try await dao.fetchAll().first { $0.id == id })
            // 정규화 없이 그대로 저장된다 — NFD는 NFD로 남아 스칼라 수가 카운터와 같다
            #expect(Array(stored.name.unicodeScalars) == Array(saved.unicodeScalars), "\(name)")
        }
        for name in rejected {
            #expect(TransactionCategory.validatedName(name) == nil, "\(name)")
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            await #expect(throws: (any Error).self, "\(name)") {
                try await dao.add(TransactionCategory(id: UUID(), type: .expense, name: trimmed, colorKey: "orange", sortOrder: 0))
            }
        }
    }

    @Test func add_nameLongerThanLimit_isRejectedByDatabase() async throws {
        let dao = CategoryDAO(database: try TestDatabase.make())
        let tooLong = TransactionCategory(id: UUID(), type: .expense, name: "123456789", colorKey: "orange", sortOrder: 0)
        await #expect(throws: (any Error).self) { try await dao.add(tooLong) }
    }

    @Test func delete_movesTransactionsToUncategorized_inOneTransaction_andKeepsDefaults() async throws {
        let database = try TestDatabase.make()
        let dao = CategoryDAO(database: database)
        let transactions = TransactionDAO(database: database)
        let delivery = TransactionCategory(id: UUID(), type: .expense, name: "배달", colorKey: "orange", sortOrder: 0)
        try await dao.add(delivery)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let chicken = Transaction(id: UUID(), type: .expense, amount: 20_000, category: delivery, title: "치킨", date: now)
        let lunch = Transaction(id: UUID(), type: .expense, amount: 9_000, category: .Default.food, title: "점심", date: now)
        try await transactions.save(chicken)
        try await transactions.save(lunch)

        try await dao.delete(id: delivery.id)

        #expect(try await dao.fetchAll().contains { $0.id == delivery.id } == false)
        let saved = try await transactions.fetch(DateInterval(start: .distantPast, end: .distantFuture))
        #expect(saved.first { $0.id == chicken.id }?.category == .Default.uncategorized)
        #expect(saved.first { $0.id == chicken.id }?.amount == 20_000)
        #expect(saved.first { $0.id == lunch.id }?.category == .Default.food)

        // 기본 카테고리(미분류 포함)는 지우지 않고 아무것도 바꾸지 않는다
        for id in [TransactionCategory.Default.food.id, TransactionCategory.Default.uncategorized.id] {
            await #expect(throws: CategoryDAOError.cannotDeleteDefault) { try await dao.delete(id: id) }
        }
        #expect(try await transactions.fetch(DateInterval(start: .distantPast, end: .distantFuture)).first { $0.id == lunch.id }?.category == .Default.food)
    }

    @Test func update_changesNameIconColor_keepsTypeDefaultAndOrder() async throws {
        let dao = CategoryDAO(database: try TestDatabase.make())
        var food = TransactionCategory.Default.food
        food.name = "밥"
        food.iconKey = "cafe"
        food.colorKey = "blue"
        food.isDefault = false
        food.sortOrder = 99

        try await dao.update(food)

        let saved = try #require(try await dao.fetchAll().first { $0.id == food.id })
        #expect(saved.name == "밥")
        #expect(saved.iconKey == "cafe")
        #expect(saved.colorKey == "blue")
        #expect(saved.isDefault == true)
        #expect(saved.sortOrder == TransactionCategory.Default.food.sortOrder)
    }
}

struct FixedExpenseDAOTests {
    @Test func save_appendsThenUpdatesInPlace() async throws {
        let dao = FixedExpenseDAO(database: try TestDatabase.make())
        var netflix = FixedExpense(id: UUID(), name: "넷플릭스", amount: 13_500, sortOrder: 0)
        let rent = FixedExpense(id: UUID(), name: "월세", amount: 500_000, sortOrder: 0)
        try await dao.save(netflix)
        try await dao.save(rent)

        netflix.amount = 17_000
        try await dao.save(netflix)

        let items = try await dao.fetchAll()
        #expect(items.map(\.name) == ["넷플릭스", "월세"])
        #expect(items.map(\.sortOrder) == [0, 1])
        #expect(items.first?.amount == 17_000)
    }

    @Test func setEnabled_andDelete() async throws {
        let dao = FixedExpenseDAO(database: try TestDatabase.make())
        let item = FixedExpense(id: UUID(), name: "통신요금", amount: 55_000, sortOrder: 0)
        try await dao.save(item)

        try await dao.setEnabled(item.id, false)
        #expect(try await dao.fetchAll().first?.isEnabled == false)

        try await dao.delete(item.id)
        #expect(try await dao.fetchAll().isEmpty)
    }
}
