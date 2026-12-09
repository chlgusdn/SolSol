import Domain
import Foundation
import SQLiteData

struct CategoryDAO: Sendable {
    let database: any DatabaseWriter

    func fetchAll() async throws -> [TransactionCategory] {
        try await database.read { db in try Self.fetchAll(in: db) }
    }

    /// 같은 유형의 맨 뒤 정렬 순서로 추가한다
    func add(_ category: TransactionCategory) async throws {
        let base = CategoryMapper.toRecord(category)
        try await database.write { db in
            var record = base
            // 미분류(sortOrder 999)는 숨은 카테고리라 순서 계산에서 뺀다
            let last = try CategoryRecord
                .where { $0.type.eq(record.type) && $0.id.neq(TransactionCategory.Default.uncategorized.id) }
                .select { $0.sortOrder.max() }
                .fetchOne(db) ?? nil
            record.sortOrder = (last ?? 0) + 1
            try CategoryRecord.insert { record }.execute(db)
        }
    }

    /// 이름·아이콘·색만 바꾼다. 유형·기본 여부·정렬 순서는 그대로 둔다
    func update(_ category: TransactionCategory) async throws {
        try await database.write { db in
            try CategoryRecord
                .where { $0.id.eq(category.id) }
                .update {
                    $0.name = category.name
                    $0.colorKey = category.colorKey
                    $0.iconKey = category.iconKey
                }
                .execute(db)
        }
    }

    /// 사용자 카테고리를 지운다. 그 거래는 "미분류"로 옮기고, 한 트랜잭션으로 처리해 실패하면 둘 다 되돌린다.
    /// 기본 카테고리는 지우지 않는다
    func delete(id: TransactionCategory.ID) async throws {
        try await database.write { db in
            guard let record = try CategoryRecord.where({ $0.id.eq(id) }).fetchOne(db), !record.isDefault else {
                throw CategoryDAOError.cannotDeleteDefault
            }
            try TransactionRecord
                .where { $0.categoryID.eq(id) }
                .update { $0.categoryID = TransactionCategory.Default.uncategorized.id }
                .execute(db)
            try CategoryRecord.where { $0.id.eq(id) }.delete().execute(db)
        }
    }

    func observeAll() -> AsyncThrowingStream<[TransactionCategory], any Error> {
        observeDatabase(database) { db in try Self.fetchAll(in: db) }
    }

    private static func fetchAll(in db: Database) throws -> [TransactionCategory] {
        try CategoryRecord
            .order { ($0.type, $0.sortOrder) }
            .fetchAll(db)
            .map(CategoryMapper.toDomain)
    }
}

enum CategoryDAOError: Error, Equatable {
    case cannotDeleteDefault
}
