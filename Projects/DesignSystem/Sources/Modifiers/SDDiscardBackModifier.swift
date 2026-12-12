import SwiftUI

/// 입력 화면 뒤로가기 — 내용이 바뀌었으면 기본 뒤로가기(와 밀어서 뒤로가기)를 막고 직접 만든 ← 버튼으로 바꾼다.
/// 버튼은 `onBack`만 부르고, "작성 중인 내용을 버릴까요?" 확인은 화면의 Feature가 띄운다
struct SDDiscardBackModifier: ViewModifier {
    let hasChanges: Bool
    let tint: Color?
    let onBack: () -> Void

    /// 직접 만든 ← — 기본 뒤로가기와 같은 크기·자리에 두어 내용이 바뀌는 순간 화살표가 움직이지 않게 한다.
    /// - iOS 26부터: 툴바가 아이콘 버튼을 44 유리 원으로 그린다(기본 뒤로가기와 같은 모양·터치 영역). 크기나 당김을 주면 캡슐이 넓어지거나 화살표가 잘려서 아이콘만 넘긴다.
    /// - iOS 18~25: 툴바 왼쪽 항목이 기본 뒤로가기 화살표보다 `navigationBackInset`만큼 안쪽에 놓여 그만큼 당기고, 터치 영역 44를 직접 준다.
    @ViewBuilder
    private var backLabel: some View {
        let icon = SDIcon.back.image
            .font(.system(size: SDSize.navigationBackIcon, weight: .semibold))
            .foregroundStyle(tint ?? DesignSystemAsset.primaryStrong.swiftUIColor)
        if #available(iOS 26, *) {
            icon
        } else {
            icon
                .frame(width: SDSize.touchTarget, height: SDSize.touchTarget, alignment: .leading)
                .contentShape(Rectangle())
                .offset(x: -SDSize.navigationBackInset)
        }
    }

    func body(content: Content) -> some View {
        content
            // 기본 뒤로가기를 숨기면 밀어서 뒤로가기도 함께 꺼진다
            .navigationBarBackButtonHidden(hasChanges)
            .toolbar {
                if hasChanges {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: onBack) { backLabel }
                            .accessibilityLabel("뒤로")
                    }
                }
            }
    }
}

public extension View {
    /// 바뀐 게 있으면 뒤로가기를 `onBack`으로 돌린다
    func sdDiscardableBack(hasChanges: Bool, tint: Color? = nil, onBack: @escaping () -> Void) -> some View {
        modifier(SDDiscardBackModifier(hasChanges: hasChanges, tint: tint, onBack: onBack))
    }
}

#Preview {
    NavigationStack {
        NavigationLink("열기") {
            Text("입력 화면")
                .sdDiscardableBack(hasChanges: true) {}
        }
    }
}
