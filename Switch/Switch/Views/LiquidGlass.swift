//
//  LiquidGlass.swift
//  Switch
//
//  说明：Apple 在较新系统中提供 SwiftUI `glassEffect`（Liquid Glass）。
//  当前工程所用 Xcode / SDK 若尚未包含该 API，此处用系统 Material + 折射感描边 + 景深阴影做「拟态」，
//  日后升级 SDK 后可在本文件内改为调用官方 `.glassEffect(...)`。
//

import SwiftUI

// MARK: - 调色：单一强调色相（蓝）+ 提亮色，避免多霓虹色并存

enum LiquidGlassPalette {
    /// 主强调色（按钮、描边、点缀）
    static let accent = Color(red: 0.22, green: 0.55, blue: 1.0)
    /// 同色相高光（顶光、渐变第二点）
    static let accentGlow = Color(red: 0.38, green: 0.78, blue: 1.0)

    static func accentSoftFill(opacity: Double = 0.11) -> Color {
        accent.opacity(opacity)
    }

    static func accentSoftStroke(opacity: Double = 0.32) -> Color {
        accent.opacity(opacity)
    }

    /// 主按钮渐变（手动配置 / 授权等）
    static var primaryButtonGradient: LinearGradient {
        LinearGradient(
            colors: [accentGlow.opacity(0.92), accent],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    /// 窗口大背景：浅蓝灰单色相连片，深色午夜蓝
    static func shellGradient(for scheme: ColorScheme) -> [Color] {
        if scheme == .light {
            let a = Color(red: 0.93, green: 0.96, blue: 1.0)
            let b = Color(red: 0.91, green: 0.94, blue: 0.99)
            return [a, b, a]
        }
        return [
            Color(red: 0.07, green: 0.09, blue: 0.16),
            Color(red: 0.05, green: 0.06, blue: 0.13),
            Color(red: 0.09, green: 0.08, blue: 0.17)
        ]
    }

    static func solidCardFill(for scheme: ColorScheme) -> Color {
        scheme == .light
            ? Color(red: 0.96, green: 0.98, blue: 1.0)
            : Color(red: 0.11, green: 0.12, blue: 0.20)
    }

    static func materialChromaWash(for scheme: ColorScheme) -> Color {
        scheme == .light
            ? accentGlow.opacity(0.12)
            : accent.opacity(0.13)
    }

    static func cardTopSheen(for scheme: ColorScheme) -> [Color] {
        if scheme == .light {
            return [accentGlow.opacity(0.42), Color.clear]
        }
        return [accentGlow.opacity(0.22), Color.clear]
    }

    static func cardDropShadow(for scheme: ColorScheme) -> Color {
        scheme == .light
            ? accent.opacity(0.14)
            : Color.black.opacity(0.42)
    }

    static func modifierKeyIdleFill(for scheme: ColorScheme) -> Color {
        scheme == .light
            ? Color(red: 0.95, green: 0.97, blue: 1.0)
            : Color(red: 0.13, green: 0.14, blue: 0.22).opacity(0.88)
    }

    static func modifierKeySelectedWash(for scheme: ColorScheme) -> Color {
        accent.opacity(scheme == .light ? 0.22 : 0.20)
    }

    static func rimStrokePrimary(for scheme: ColorScheme) -> Color {
        accent.opacity(scheme == .light ? 0.34 : 0.38)
    }

    static func tabSelectedSolidFill(for scheme: ColorScheme) -> Color {
        scheme == .light
            ? Color(red: 0.90, green: 0.94, blue: 1.0)
            : Color(red: 0.14, green: 0.16, blue: 0.26)
    }

    static func tabSelectedLegacyStroke(for scheme: ColorScheme) -> Color {
        accent.opacity(0.42)
    }

    /// 玻璃卡片描边（仅 accent ↔ accentGlow）
    static func glassRimGradient(for scheme: ColorScheme) -> LinearGradient {
        if scheme == .light {
            return LinearGradient(
                colors: [accentGlow.opacity(0.65), accent.opacity(0.38)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [accentGlow.opacity(0.45), Color.black.opacity(0.22)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - 窗口级背景（通透层次）

struct LiquidGlassWindowBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: LiquidGlassPalette.shellGradient(for: colorScheme),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if #available(macOS 12.0, *) {
                Color.clear
                    .background(.thinMaterial)
            }

            LinearGradient(
                colors: [
                    LiquidGlassPalette.accentGlow.opacity(colorScheme == .light ? 0.10 : 0.08),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}

// MARK: - 圆角面板（卡片 / 分组）

private struct LiquidGlassRoundedPanel: ViewModifier {
    var cornerRadius: CGFloat
    var shadowRadius: CGFloat
    var shadowY: CGFloat

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background(cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: LiquidGlassPalette.cardDropShadow(for: colorScheme), radius: shadowRadius, x: 0, y: shadowY)
    }

    @ViewBuilder
    private var cardBackground: some View {
        ZStack {
            if #available(macOS 12.0, *) {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(LiquidGlassPalette.materialChromaWash(for: colorScheme))
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(LiquidGlassPalette.solidCardFill(for: colorScheme))
            }

            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    specularBorder,
                    lineWidth: 1
                )

            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: LiquidGlassPalette.cardTopSheen(for: colorScheme),
                        startPoint: .top,
                        endPoint: .center
                    )
                )
                .frame(maxHeight: .infinity)
                .mask(
                    LinearGradient(
                        colors: [.black, .clear],
                        startPoint: .top,
                        endPoint: UnitPoint(x: 0.5, y: 0.42)
                    )
                )
        }
    }

    private var specularBorder: LinearGradient {
        LiquidGlassPalette.glassRimGradient(for: colorScheme)
    }
}

// MARK: - 胶囊（版本号等）

private struct LiquidGlassCapsulePanel: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background(capsuleBackground)
            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
    }

    @ViewBuilder
    private var capsuleBackground: some View {
        ZStack {
            if #available(macOS 12.0, *) {
                Capsule(style: .continuous)
                    .fill(.ultraThinMaterial)
                Capsule(style: .continuous)
                    .fill(LiquidGlassPalette.materialChromaWash(for: colorScheme))
            } else {
                Capsule(style: .continuous)
                    .fill(LiquidGlassPalette.solidCardFill(for: colorScheme).opacity(0.95))
            }
            Capsule(style: .continuous)
                .strokeBorder(LiquidGlassPalette.glassRimGradient(for: colorScheme), lineWidth: 0.85)
        }
    }
}

// MARK: - 顶部分段控件槽（设置 Tab）

private struct LiquidGlassTabRail: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
            .background(tabRailBackground)
            .shadow(color: Color.black.opacity(0.06), radius: 12, x: 0, y: 4)
    }

    @ViewBuilder
    private var tabRailBackground: some View {
        ZStack {
            if #available(macOS 12.0, *) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(LiquidGlassPalette.materialChromaWash(for: colorScheme))
            } else {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(LiquidGlassPalette.solidCardFill(for: colorScheme))
            }
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(LiquidGlassPalette.glassRimGradient(for: colorScheme), lineWidth: 0.75)
        }
    }
}

extension View {
    /// 大圆角玻璃卡片（关于页功能列表、设置内分组等）
    func liquidGlassCard(cornerRadius: CGFloat = 14, shadowRadius: CGFloat = 20, shadowY: CGFloat = 10) -> some View {
        modifier(LiquidGlassRoundedPanel(cornerRadius: cornerRadius, shadowRadius: shadowRadius, shadowY: shadowY))
    }

    func liquidGlassCapsule() -> some View {
        modifier(LiquidGlassCapsulePanel())
    }

    /// 设置页顶部 Tab 容器
    func liquidGlassTabRail() -> some View {
        modifier(LiquidGlassTabRail())
    }
}
