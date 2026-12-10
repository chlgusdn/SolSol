import Foundation

/// 거래 카테고리. 기본 카테고리는 마이그레이션에서 고정 id로 생성되고, 사용자는 지출 카테고리를 추가할 수 있다
public struct TransactionCategory: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var type: TransactionType
    public var name: String
    /// DesignSystem `SDCategoryColor`의 rawValue (`orange`, `brown`, `blue`, `purple`, `teal`, `indigo`, 수입 `brand`, 미분류 `gray`)
    public var colorKey: String
    /// DesignSystem `SDIcon`의 case 이름 (`food`, `cafe`, `tag` …)
    public var iconKey: String
    public var isDefault: Bool
    public var sortOrder: Int

    public init(
        id: UUID,
        type: TransactionType,
        name: String,
        colorKey: String,
        iconKey: String = TransactionCategory.customIconKey,
        isDefault: Bool = false,
        sortOrder: Int
    ) {
        self.id = id
        self.type = type
        self.name = name
        self.colorKey = colorKey
        self.iconKey = iconKey
        self.isDefault = isDefault
        self.sortOrder = sortOrder
    }

    /// 카테고리 이름 최대 글자 수
    public static let nameLimit = 8
    /// 사용자 카테고리 아이콘
    public static let customIconKey = "tag"
    /// "미분류"처럼 사용자가 고르거나 관리하지 않는 시스템 카테고리
    public var isSystem: Bool { id == Default.uncategorized.id }

    /// 시스템이 쓰는 이름 — 사용자가 카테고리 이름으로 쓸 수 없다
    public static let reservedNames: Set<String> = ["미분류"]

    /// 앞뒤 공백을 제거하고 1…`nameLimit`자면 이름을, 아니면 nil을 돌려준다.
    /// 글자 수는 DB `length()`와 같게 유니코드 스칼라 개수로 센다 (이모지 조합·조합형 한글은 여러 개로 셈)
    public static func validatedName(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...nameLimit).contains(trimmed.unicodeScalars.count) else { return nil }
        return trimmed
    }
}

// MARK: - 기본 카테고리

extension TransactionCategory {
    /// 마이그레이션 `v2`가 생성하는 기본 카테고리 (id 고정). 색은 `v4`에서 바뀐 값
    public enum Default {
        public static let income = TransactionCategory(
            id: fixedID(0x01, 0x00),
            type: .income, name: "수입", colorKey: "brand", iconKey: "money", isDefault: true, sortOrder: 0
        )
        public static let food = expense(1, "식비", color: "orange", icon: "food")
        public static let cafe = expense(2, "카페", color: "brown", icon: "cafe")
        public static let transport = expense(3, "교통", color: "blue", icon: "transport")
        public static let shopping = expense(4, "쇼핑", color: "purple", icon: "shopping")
        public static let leisure = expense(5, "레저", color: "teal", icon: "leisure")
        public static let subscription = expense(6, "구독", color: "indigo", icon: "repeat")

        /// 마이그레이션 `v4`가 만드는 숨은 지출 카테고리. 사용자 카테고리를 지우면 그 거래가 여기로 옮겨진다.
        /// 거래 입력 칩·카테고리 관리 목록에는 보이지 않고, 거래 행·상세·통계에는 회색으로 보인다
        public static let uncategorized = TransactionCategory(
            id: fixedID(0x02, 0x00),
            type: .expense, name: "미분류", colorKey: "gray", iconKey: "tag", isDefault: true, sortOrder: 999
        )

        public static let expenses: [TransactionCategory] = [food, cafe, transport, shopping, leisure, subscription]
        public static let all: [TransactionCategory] = [income] + expenses

        private static func expense(_ order: Int, _ name: String, color: String, icon: String) -> TransactionCategory {
            TransactionCategory(
                id: fixedID(0x02, UInt8(order)),
                type: .expense, name: name, colorKey: color, iconKey: icon, isDefault: true, sortOrder: order
            )
        }

        /// 마이그레이션 SQL의 고정 id `00000000-0000-0000-0000-00000000HHLL`와 같은 값. 문자열 파싱 없이 바이트로 만든다
        private static func fixedID(_ high: UInt8, _ low: UInt8) -> UUID {
            UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, high, low))
        }
    }
}
