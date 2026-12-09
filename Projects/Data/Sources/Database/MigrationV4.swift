import SQLiteData

/// v4 — 미분류 카테고리 + 카테고리 색 팔레트 교체 (ADR 22.15)
/// - 숨은 지출 카테고리 "미분류"(id 고정)를 만든다. 사용자 카테고리를 지우면 그 거래가 여기로 옮겨진다
/// - 색 키를 새 팔레트로 바꾼다. 기본 카테고리는 v2 색 그대로일 때만 정해진 새 색으로, 그 밖에는 옛 키 → 새 키로 옮긴다
///
/// 행을 지우지 않는다. 다시 실행해도 결과가 같다 (미분류 중복 없음, 이미 새 키인 색은 그대로). 값은 모두 SQL 리터럴로 고정한다 (Domain 기본값이 바뀌어도 결과가 같아야 한다).
func migrateV4(_ db: Database) throws {
    try db.execute(sql: """
        INSERT INTO "categoryRecords" ("id", "type", "name", "colorKey", "iconKey", "isDefault", "sortOrder")
        VALUES ('00000000-0000-0000-0000-000000000200', 'expense', '미분류', 'gray', 'tag', 1, 999)
        ON CONFLICT("id") DO NOTHING
        """)

    // 사용자가 PR2 편집 화면에서 바꾼 기본 카테고리 색은 덮어쓰지 않는다
    try db.execute(sql: """
        UPDATE "categoryRecords" SET "colorKey" = CASE "id"
            WHEN '00000000-0000-0000-0000-000000000201' THEN 'orange'
            WHEN '00000000-0000-0000-0000-000000000202' THEN 'brown'
            WHEN '00000000-0000-0000-0000-000000000203' THEN 'blue'
            WHEN '00000000-0000-0000-0000-000000000204' THEN 'purple'
            WHEN '00000000-0000-0000-0000-000000000205' THEN 'teal'
            WHEN '00000000-0000-0000-0000-000000000206' THEN 'indigo'
        END
        WHERE ("id", "colorKey") IN (
            VALUES
                ('00000000-0000-0000-0000-000000000201', 'red'),
                ('00000000-0000-0000-0000-000000000202', 'amber'),
                ('00000000-0000-0000-0000-000000000203', 'green'),
                ('00000000-0000-0000-0000-000000000204', 'purple'),
                ('00000000-0000-0000-0000-000000000205', 'blue'),
                ('00000000-0000-0000-0000-000000000206', 'blue')
        )
        """)

    // 남은 옛 키 (사용자 카테고리, 색을 바꾼 기본 카테고리). 수입의 'brand'는 그대로 둔다
    try db.execute(sql: """
        UPDATE "categoryRecords" SET "colorKey" = CASE "colorKey"
            WHEN 'red' THEN 'orange'
            WHEN 'amber' THEN 'brown'
            WHEN 'green' THEN 'teal'
            WHEN 'brand' THEN 'teal'
            ELSE "colorKey"
        END
        WHERE "type" = 'expense' AND "colorKey" IN ('red', 'amber', 'green', 'brand')
        """)
}
