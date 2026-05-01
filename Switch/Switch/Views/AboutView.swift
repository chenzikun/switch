//
//  AboutView.swift
//  Switch
//
//  Created by zicorn on 2025/6/25.
//

import SwiftUI
import AppKit

// MARK: - 品牌色与装饰（与手势图标中的蓝青调呼应）
private enum AboutPalette {
    /// 主品牌蓝
    static let brand = Color(red: 0.22, green: 0.48, blue: 0.98)
    /// 辅色：青、紫，用于网格与光斑
    static let aqua = Color(red: 0.35, green: 0.82, blue: 0.92)
    static let violet = Color(red: 0.55, green: 0.38, blue: 0.98)
    static let deepBlue = Color(red: 0.08, green: 0.22, blue: 0.52)

    static func orbOpacity(for scheme: ColorScheme) -> Double {
        scheme == .dark ? 0.22 : 0.32
    }
}

/// 斜线网格（无 Canvas，兼容旧系统）
private struct DiagonalLineGridShape: Shape {
    private let step: CGFloat = 14

    func path(in rect: CGRect) -> Path {
        var path = Path()
        var x: CGFloat = -rect.height
        while x < rect.width + rect.height {
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x + rect.height, y: rect.height))
            x += step
        }
        return path
    }
}

/// 背景装饰：柔光色块 + 细网格，形成「图形样式」而不抢正文
private struct AboutDecorativeBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // 底层：斜向多色细线网格
                DiagonalLineGridShape()
                    .stroke(
                        LinearGradient(
                            colors: [
                                AboutPalette.brand.opacity(0.14),
                                AboutPalette.aqua.opacity(0.1),
                                AboutPalette.violet.opacity(0.12)
                            ],
                            startPoint: .zero,
                            endPoint: UnitPoint.bottomTrailing
                        ),
                        lineWidth: 0.55
                    )
                    .frame(width: geo.size.width, height: geo.size.height)
                    .opacity(colorScheme == .dark ? 0.45 : 0.65)

            // 柔光色块（模糊圆）
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            AboutPalette.brand.opacity(AboutPalette.orbOpacity(for: colorScheme)),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 160
                    )
                )
                .frame(width: 280, height: 280)
                .offset(x: -120, y: -40)
                .blur(radius: 28)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            AboutPalette.violet.opacity(AboutPalette.orbOpacity(for: colorScheme) * 0.85),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 140
                    )
                )
                .frame(width: 240, height: 240)
                .offset(x: 150, y: 80)
                .blur(radius: 32)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            AboutPalette.aqua.opacity(AboutPalette.orbOpacity(for: colorScheme) * 0.7),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 100
                    )
                )
                .frame(width: 200, height: 200)
                .offset(x: 40, y: 220)
                .blur(radius: 24)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .allowsHitTesting(false)
    }
}

/// 「关于」：色彩 + 图形层次 + 图标资源顺序不变
struct AboutView: View {
    let onClose: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var appDisplayName: String {
        (Bundle.main.infoDictionary?["CFBundleName"] as? String) ?? "Switch"
    }

    private var shortVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "—"
    }

    private var buildVersion: String {
        (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? ""
    }

    private var copyrightLine: String {
        (Bundle.main.infoDictionary?["NSHumanReadableCopyright"] as? String) ?? "© Switch"
    }

    private var aboutIcon: NSImage {
        if let path = Bundle.main.path(forResource: "switch", ofType: "png"),
           let img = NSImage(contentsOfFile: path) {
            return img
        }
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let img = NSImage(contentsOf: url) {
            return img
        }
        if let appIcon = NSApp.applicationIconImage {
            return appIcon
        }
        return NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil)!
    }

    var body: some View {
        ZStack(alignment: .top) {
            LiquidGlassWindowBackdrop()

            // 顶部：品牌色条 + 装饰底
            VStack(spacing: 0) {
                ZStack(alignment: .top) {
                    LinearGradient(
                        colors: [
                            AboutPalette.brand.opacity(colorScheme == .dark ? 0.35 : 0.5),
                            AboutPalette.violet.opacity(colorScheme == .dark ? 0.2 : 0.28),
                            AboutPalette.deepBlue.opacity(colorScheme == .dark ? 0.15 : 0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(height: 118)
                    .overlay(
                        AboutDecorativeBackdrop()
                            .frame(height: 118)
                            .clipped()
                    )

                    // 顶部细波纹线（图形点缀）
                    WaveLine()
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.35),
                                    AboutPalette.aqua.opacity(0.5),
                                    Color.white.opacity(0.2)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            lineWidth: 1.2
                        )
                        .frame(height: 14)
                        .offset(y: 96)
                }
                .frame(height: 118)

                Color.clear
                    .frame(maxHeight: .infinity)
            }
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                Spacer().frame(height: 24)

                iconCluster

                Spacer().frame(height: 18)

                titleBlock

                versionCapsule
                    .padding(.top, 12)

                Text(NSLocalizedString("about_tagline", comment: ""))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color(NSColor.secondaryLabelColor))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 44)
                    .padding(.top, 12)

                featureGroup
                    .padding(.horizontal, 26)
                    .padding(.top, 20)

                Spacer(minLength: 12)

                Text(copyrightLine)
                    .font(.system(size: 11))
                    .foregroundColor(Color(NSColor.tertiaryLabelColor))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
                    .padding(.bottom, 12)

                brandFooter
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 500, height: 580)
    }

    // MARK: - 图标区：外环 + 光晕（素材仍为同一套加载逻辑）

    private var iconCluster: some View {
        ZStack {
            // 外环：双色描边圆
            Circle()
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [
                            AboutPalette.brand,
                            AboutPalette.aqua,
                            AboutPalette.violet,
                            AboutPalette.brand
                        ]),
                        center: .center
                    ),
                    lineWidth: 3
                )
                .frame(width: 148, height: 148)
                .opacity(0.85)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            AboutPalette.brand.opacity(colorScheme == .dark ? 0.25 : 0.18),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 20,
                        endRadius: 88
                    )
                )
                .frame(width: 156, height: 156)
                .blur(radius: 8)

            Image(nsImage: aboutIcon)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: 120, height: 120)
                .shadow(color: AboutPalette.deepBlue.opacity(0.35), radius: 20, x: 0, y: 10)
                .shadow(color: Color.black.opacity(0.12), radius: 6, x: 0, y: 3)
        }
    }

    // MARK: - 标题：渐变字 + 轻微字间距

    private var titleBlock: some View {
        Group {
            if #available(macOS 12.0, *) {
                Text(appDisplayName)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .tracking(-0.6)
                    .foregroundStyle(
                        LinearGradient(
                            colors: colorScheme == .dark
                                ? [
                                    Color.white.opacity(0.95),
                                    AboutPalette.aqua,
                                    AboutPalette.brand
                                ]
                                : [
                                    AboutPalette.deepBlue,
                                    AboutPalette.brand,
                                    AboutPalette.aqua.opacity(0.95)
                                ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            } else {
                Text(appDisplayName)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .tracking(-0.6)
                    .foregroundColor(colorScheme == .dark ? AboutPalette.aqua : AboutPalette.brand)
            }
        }
    }

    private var versionCapsule: some View {
        Text(versionLine)
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundColor(Color(NSColor.labelColor))
            .padding(.horizontal, 16)
            .padding(.vertical, 7)
            .liquidGlassCapsule()
    }

    private var versionLine: String {
        let prefix = NSLocalizedString("about_version_label", comment: "")
        if buildVersion.isEmpty {
            return "\(prefix) \(shortVersion)"
        }
        return "\(prefix) \(shortVersion) · \(buildVersion)"
    }

    // MARK: - 功能分组：每行独立色标 + 圆角图标底

    private var featureGroup: some View {
        VStack(alignment: .leading, spacing: 0) {
            featureRow(
                symbol: "command",
                key: "about_feature_hotkeys",
                tint: AboutPalette.brand,
                barColors: [AboutPalette.brand, AboutPalette.aqua]
            )
            insetDivider
            featureRow(
                symbol: "square.grid.3x2.fill",
                key: "about_feature_dock",
                tint: AboutPalette.violet,
                barColors: [AboutPalette.violet, AboutPalette.brand.opacity(0.7)]
            )
            insetDivider
            featureRow(
                symbol: "line.horizontal.3",
                key: "about_feature_menubar",
                tint: AboutPalette.aqua,
                barColors: [AboutPalette.aqua, AboutPalette.violet.opacity(0.75)]
            )
        }
        .padding(.vertical, 6)
        .liquidGlassCard(cornerRadius: 14, shadowRadius: 22, shadowY: 12)
    }

    private var insetDivider: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [
                        AboutPalette.brand.opacity(0.15),
                        Color(NSColor.separatorColor),
                        AboutPalette.violet.opacity(0.12)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: 1)
            .padding(.leading, 56)
    }

    private func featureRow(symbol: String, key: String, tint: Color, barColors: [Color]) -> some View {
        HStack(alignment: .center, spacing: 14) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(
                    LinearGradient(colors: barColors, startPoint: .top, endPoint: .bottom)
                )
                .frame(width: 4, height: 36)

            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint.opacity(colorScheme == .dark ? 0.22 : 0.14))
                if #available(macOS 12.0, *) {
                    Image(systemName: symbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [tint, tint.opacity(0.75)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                } else {
                    Image(systemName: symbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(tint)
                }
            }
            .frame(width: 40, height: 40)

            Text(NSLocalizedString(key, comment: ""))
                .font(.system(size: 13))
                .foregroundColor(Color(NSColor.labelColor))
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    private var brandFooter: some View {
        ZStack {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            AboutPalette.deepBlue,
                            AboutPalette.brand,
                            AboutPalette.aqua,
                            AboutPalette.violet
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
            // 高光条
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.25),
                            Color.clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 5)
                .offset(y: -1)
        }
        .frame(height: 5)
    }
}

// MARK: - 顶部波浪装饰线

private struct WaveLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let midY = rect.midY
        let amp: CGFloat = 3
        path.move(to: CGPoint(x: 0, y: midY))
        var x: CGFloat = 0
        let step: CGFloat = 8
        while x <= w {
            let y = midY + sin(x / 14) * amp
            path.addLine(to: CGPoint(x: x, y: y))
            x += step
        }
        path.addLine(to: CGPoint(x: w, y: midY))
        return path
    }
}

#Preview {
    AboutView(onClose: {})
}
