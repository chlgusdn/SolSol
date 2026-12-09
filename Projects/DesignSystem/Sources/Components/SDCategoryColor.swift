import SwiftUI

/// 카테고리 색. DB에는 `rawValue` 키로 저장한다 (ADR 22.15).
/// 점·막대·아이콘 배경에만 쓰고 글자색으로는 쓰지 않는다
public enum SDCategoryColor: String, CaseIterable, Sendable {
    case orange, brown, blue, purple, teal, indigo
    /// 수입 카테고리 전용 — 팔레트에서 고르지 않는다
    case brand
    /// "미분류" 전용 — 팔레트에서 고르지 않는다
    case gray

    /// 사용자가 카테고리 추가·편집에서 고르는 6색 (기본 6종 순서와 같다)
    public static let palette: [SDCategoryColor] = [.orange, .brown, .blue, .purple, .teal, .indigo]

    /// VoiceOver용 이름
    public var displayName: String {
        switch self {
        case .orange: "주황"
        case .brown: "갈색"
        case .blue: "파랑"
        case .purple: "보라"
        case .teal: "청록"
        case .indigo: "남색"
        case .brand: "쏠쏠 초록"
        case .gray: "회색"
        }
    }

    public var color: Color {
        switch self {
        case .orange: DesignSystemAsset.categoryOrange.swiftUIColor
        case .brown: DesignSystemAsset.categoryBrown.swiftUIColor
        case .blue: DesignSystemAsset.categoryBlue.swiftUIColor
        case .purple: DesignSystemAsset.categoryPurple.swiftUIColor
        case .teal: DesignSystemAsset.categoryTeal.swiftUIColor
        case .indigo: DesignSystemAsset.categoryIndigo.swiftUIColor
        case .brand: DesignSystemAsset.categoryBrand.swiftUIColor
        case .gray: DesignSystemAsset.categoryGray.swiftUIColor
        }
    }
}
