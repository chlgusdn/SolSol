import Domain
import Foundation
import SQLiteData

struct SettingsDAO: Sendable {
    let database: any DatabaseWriter

    func isOnboardingCompleted() async throws -> Bool {
        try await database.read { db in
            try AppSettingRecord
                .where { $0.key.eq(AppSettingRecord.Key.onboardingCompleted) }
                .fetchOne(db)?
                .value == "true"
        }
    }

    func completeOnboarding() async throws {
        try await database.write { db in
            try AppSettingRecord.upsert {
                AppSettingRecord(key: AppSettingRecord.Key.onboardingCompleted, value: "true")
            }
            .execute(db)
        }
    }

    /// 단일 트랜잭션으로 모든 사용자 데이터를 지우고 기본 카테고리를 원래 값으로 되돌린다.
    /// `appSettings`(온보딩 완료 여부)는 건드리지 않으며, 중간에 실패하면 전체 롤백한다
    func resetAllData() async throws {
        try await database.write { db in
            try TransactionRecord.delete().execute(db)
            try BudgetRecord.delete().execute(db)
            try BudgetResultRecord.delete().execute(db)
            try FixedExpenseRecord.delete().execute(db)
            try CategoryRecord.where { $0.isDefault.eq(false) }.delete().execute(db)
            for category in TransactionCategory.Default.all + [TransactionCategory.Default.uncategorized] {
                try CategoryRecord.upsert {
                    CategoryMapper.toRecord(category)
                }
                .execute(db)
            }
        }
    }
}
