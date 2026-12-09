import Testing
import UIKit
@testable import DesignSystem

struct DesignSystemTests {
    @Test func customFonts_areRegistered() {
        _ = SDFont.shared
        for font in DesignSystemFontFamily.allCustomFonts {
            #expect(UIFont(name: font.name, size: 12) != nil, "\(font.name) not registered")
        }
    }

    @Test func colorAssets_existInBundle() {
        let names = [
            "primary", "primaryStrong", "income", "expense", "caution", "danger", "warning",
            "background", "surface", "surfaceDark", "textPrimary", "textSecondary", "textTertiary", "inactive", "warningText", "border", "onPrimary",
            "chartIncome", "chartExpense", "calendarSunday", "calendarSaturday",
            "categoryOrange", "categoryBrown", "categoryBlue", "categoryPurple", "categoryTeal", "categoryIndigo",
            "categoryBrand", "categoryGray"
        ]
        for name in names {
            #expect(UIColor(named: name, in: .module, compatibleWith: nil) != nil, "\(name) missing")
        }
    }

    @Test func categoryColor_roundTripsRawValue() {
        for color in SDCategoryColor.allCases {
            #expect(SDCategoryColor(rawValue: color.rawValue) == color)
        }
    }

    /// 팔레트 6색은 기본 6종 순서(식비·카페·교통·쇼핑·레저·구독)와 같고, 수입·미분류 전용 색은 고를 수 없다
    @Test func categoryPalette_isSixUserColors_withoutReservedOnes() {
        #expect(SDCategoryColor.palette.map(\.rawValue) == ["orange", "brown", "blue", "purple", "teal", "indigo"])
        #expect(!SDCategoryColor.palette.contains(.brand))
        #expect(!SDCategoryColor.palette.contains(.gray))
    }

    @Test func designTokens_matchDesignDocument() {
        #expect(SDSize.ctaHeight == 54)
        #expect(SDSize.touchTarget == 44)
        #expect(SDRadius.sheet == 24)
        #expect(SDSpacing.page == 24)
        #expect(SDOpacity.disabled == 0.45)
    }

    @Test(arguments: [
        ("primary", 0x13AD5C),
        ("primaryStrong", 0x0C8645),
        ("income", 0x0C8645),
        ("textSecondary", 0x596068),
        ("inactive", 0x767E87),
        ("warningText", 0x9A5B00),
        ("expense", 0x000000),
        ("caution", 0xE5484D),
        ("danger", 0xDC1010),
        ("background", 0xF9F9F9),
        ("surfaceDark", 0x1C1C1E)
    ])
    func colorAssets_matchDesignDocument(name: String, hex: Int) throws {
        let color = try #require(UIColor(named: name, in: .module, compatibleWith: nil))
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let actual = (Int((red * 255).rounded()) << 16) | (Int((green * 255).rounded()) << 8) | Int((blue * 255).rounded())
        #expect(actual == hex, "\(name): \(String(actual, radix: 16))")
    }

    @Test func icon_initByKey_fallsBackToTag() {
        #expect(SDIcon(key: "food") == .food)
        #expect(SDIcon(key: "repeat") == .repeat)
        #expect(SDIcon(key: "unknown") == .tag)
    }

    @Test func icons_resolveToSystemSymbols() {
        for icon in SDIcon.allCases {
            #expect(UIImage(systemName: icon.systemName) != nil, "\(icon.systemName) missing")
        }
    }
}
