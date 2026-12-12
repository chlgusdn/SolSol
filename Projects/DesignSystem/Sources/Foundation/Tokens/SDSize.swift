import CoreGraphics

/// 크기 토큰
public enum SDSize {
    public static let ctaHeight: CGFloat = 54
    /// 최소 터치 영역
    public static let touchTarget: CGFloat = 44

    /// 토스트의 화면 하단 기준 위치
    public static let toastBottomOffset: CGFloat = 150
    public static let borderThin: CGFloat = 1
    public static let borderThick: CGFloat = 1.5

    public static let iconS: CGFloat = 16
    public static let iconM: CGFloat = 20
    public static let iconL: CGFloat = 24
    public static let iconXL: CGFloat = 40
    public static let iconXXL: CGFloat = 48

    /// 직접 만든 뒤로가기 화살표 크기 — iOS 기본 뒤로가기 화살표와 같은 크기
    public static let navigationBackIcon: CGFloat = 17
    /// iOS 18~25에서 툴바 왼쪽 항목은 기본 뒤로가기보다 이만큼 안쪽에 놓인다 — 직접 만든 화살표를 같은 자리로 당길 때 쓴다 (iOS 26부터는 쓰지 않는다)
    public static let navigationBackInset: CGFloat = 8
}
