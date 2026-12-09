import ComposableArchitecture
import DesignSystem
import SwiftUI

public struct SettingsView: View {
    @Bindable var store: StoreOf<SettingsFeature>

    public init(store: StoreOf<SettingsFeature>) {
        self.store = store
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SDSpacing.xl) {
                section("관리") {
                    actionRow(
                        icon: .tag,
                        iconTint: DesignSystemAsset.primary.swiftUIColor,
                        iconBackground: DesignSystemAsset.primary.swiftUIColor.opacity(SDOpacity.tint),
                        title: "카테고리 관리",
                        titleColor: DesignSystemAsset.textPrimary.swiftUIColor,
                        isLoading: false
                    ) {
                        store.send(.categoryManagementTapped)
                    }
                }

                section("데이터") {
                    actionRow(
                        icon: .alert,
                        iconTint: DesignSystemAsset.caution.swiftUIColor,
                        iconBackground: DesignSystemAsset.caution.swiftUIColor.opacity(SDOpacity.tint),
                        title: "데이터 초기화",
                        titleColor: DesignSystemAsset.caution.swiftUIColor,
                        isLoading: store.isResetting
                    ) {
                        store.send(.resetDataButtonTapped)
                    }
                } footer: {
                    if let message = store.errorMessage {
                        Text("데이터를 초기화하지 못했어요. \(message)")
                            .font(.sd.footnote)
                            .foregroundStyle(DesignSystemAsset.caution.swiftUIColor)
                    }
                }

                section("앱 정보") {
                    HStack(spacing: SDSpacing.m) {
                        iconBadge(
                            icon: .info,
                            tint: DesignSystemAsset.textSecondary.swiftUIColor,
                            background: DesignSystemAsset.border.swiftUIColor
                        )
                        Text("버전 정보")
                            .font(.sd.body)
                            .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                        Spacer(minLength: SDSpacing.s)
                        Text("v\(store.appVersion)")
                            .font(.sd.callout)
                            .foregroundStyle(DesignSystemAsset.textSecondary.swiftUIColor)
                    }
                    .padding(.vertical, SDSpacing.m)
                    .frame(minHeight: SDSize.touchTarget)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(SDSpacing.page)
        }
        .sdScreen()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("설정")
                    .font(.sd.displayBody)
                    .foregroundStyle(DesignSystemAsset.textPrimary.swiftUIColor)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .alert($store.scope(state: \.alert, action: \.alert))
    }

    private func section<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        section(title, content: content, footer: { EmptyView() })
    }

    private func section<Content: View, Footer: View>(
        _ title: String,
        @ViewBuilder content: () -> Content,
        @ViewBuilder footer: () -> Footer
    ) -> some View {
        VStack(alignment: .leading, spacing: SDSpacing.s) {
            Text(title)
                .font(.sd.footnote)
                .foregroundStyle(DesignSystemAsset.textSecondary.swiftUIColor)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                content()
            }
            .padding(.horizontal, SDSpacing.l)
            .background(RoundedRectangle(cornerRadius: SDRadius.m).fill(DesignSystemAsset.surface.swiftUIColor))
            footer()
        }
    }

    private func actionRow(
        icon: SDIcon,
        iconTint: Color,
        iconBackground: Color,
        title: String,
        titleColor: Color,
        isLoading: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: SDSpacing.m) {
                iconBadge(icon: icon, tint: iconTint, background: iconBackground)
                Text(title)
                    .font(.sd.body)
                    .foregroundStyle(titleColor)
                Spacer(minLength: SDSpacing.s)
                if isLoading {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    SDIcon.chevronRight.image
                        .font(.system(size: SDSize.iconS - SDSpacing.xs, weight: .semibold))
                        .foregroundStyle(DesignSystemAsset.inactive.swiftUIColor)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, SDSpacing.m)
            .frame(minHeight: SDSize.touchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(store.isResetting)
    }

    private func iconBadge(icon: SDIcon, tint: Color, background: Color) -> some View {
        icon.image
            .font(.system(size: SDSize.iconS, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: SDSpacing.xxxl, height: SDSpacing.xxxl)
            .background(RoundedRectangle(cornerRadius: SDRadius.s).fill(background))
            .accessibilityHidden(true)
    }
}

#Preview {
    NavigationStack {
        SettingsView(store: Store(initialState: SettingsFeature.State(appVersion: "1.0.0")) {
            SettingsFeature()
        })
    }
}
