import SwiftUI

/// 입력 화면 뒤로가기 — 내용이 바뀌었으면 기본 뒤로가기(와 밀어서 뒤로가기)를 막고 직접 만든 ← 버튼으로 바꾼다.
/// 버튼은 `onBack`만 부르고, "작성 중인 내용을 버릴까요?" 확인은 화면의 Feature가 띄운다
struct SDDiscardBackModifier: ViewModifier {
    let hasChanges: Bool
    let tint: Color?
    let onBack: () -> Void

    func body(content: Content) -> some View {
        content
            // 기본 뒤로가기를 숨기면 밀어서 뒤로가기도 함께 꺼진다
            .navigationBarBackButtonHidden(hasChanges)
            .toolbar {
                if hasChanges {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: onBack) {
                            SDIcon.back.image
                                .font(.system(size: SDSize.iconS + SDSpacing.xxs, weight: .semibold))
                                .foregroundStyle(tint ?? DesignSystemAsset.primaryStrong.swiftUIColor)
                        }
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
