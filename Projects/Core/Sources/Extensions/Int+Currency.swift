import Foundation

extension Int {
    /// "12,000원" 형식
    public var wonFormatted: String {
        "\(formatted(.number.grouping(.automatic)))원"
    }

    /// "+12,000원" / "-12,000원" 형식
    public var signedWonFormatted: String {
        let sign = self > 0 ? "+" : (self < 0 ? "-" : "")
        return "\(sign)\(Swift.abs(self).wonFormatted)"
    }

    /// "5천" / "1.2만" / "125만" — 차트 축처럼 좁은 곳 (반올림)
    public var compactFormatted: String {
        formatted(.number.notation(.compactName).locale(Locale(identifier: "ko_KR")))
    }

    /// 홈 달력 칸 금액 (PRD 3.1) — 버림이라 실제보다 크게 보이지 않는다. 부호는 붙이지 않는다
    /// - 1~9,999: "9,999" / 1만~10만 미만: 소수 첫째 자리까지 "1.2만" / 10만~1억 미만: "12만" / 1억 이상: "1.2억", "150억"
    /// - 소수 첫째 자리가 0이면 생략한다 ("1만", "1억")
    public var calendarFormatted: String {
        let value = Swift.abs(self)
        switch value {
        case ..<10_000:
            return value.formatted(.number.grouping(.automatic))
        case ..<100_000:
            return Self.truncatedTenth(value, unit: 10_000, suffix: "만")
        case ..<100_000_000:
            return "\((value / 10_000).formatted(.number.grouping(.automatic)))만"
        default:
            return Self.truncatedTenth(value, unit: 100_000_000, suffix: "억")
        }
    }

    private static func truncatedTenth(_ value: Int, unit: Int, suffix: String) -> String {
        let tenths = value / (unit / 10)
        let whole = (tenths / 10).formatted(.number.grouping(.automatic))
        return tenths % 10 == 0 ? "\(whole)\(suffix)" : "\(whole).\(tenths % 10)\(suffix)"
    }
}
