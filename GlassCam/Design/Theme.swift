import SwiftUI

enum Palette {
    static let bg = Color(red: 0.027, green: 0.035, blue: 0.055)
    static let cyan = Color(red: 0.36, green: 0.86, blue: 0.98)
    static let violet = Color(red: 0.55, green: 0.45, blue: 0.98)
}

/// Soft aurora backdrop used across all screens.
struct AuroraBackground: View {
    var body: some View {
        GeometryReader { proxy in
            aurora
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
    }

    private var aurora: some View {
        ZStack {
            Palette.bg
            Circle()
                .fill(Palette.cyan.opacity(0.26))
                .frame(width: 520, height: 520)
                .blur(radius: 140)
                .offset(x: -160, y: -320)
            Circle()
                .fill(Palette.violet.opacity(0.24))
                .frame(width: 560, height: 560)
                .blur(radius: 160)
                .offset(x: 190, y: 40)
            Circle()
                .fill(Color.teal.opacity(0.16))
                .frame(width: 460, height: 460)
                .blur(radius: 150)
                .offset(x: -90, y: 430)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }
}

struct GlassCard: ViewModifier {
    var radius: CGFloat = 26

    func body(content: Content) -> some View {
        content
            .padding(18)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

extension View {
    func glassCard(radius: CGFloat = 26) -> some View {
        modifier(GlassCard(radius: radius))
    }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .tracking(1.2)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.cyan)
                .frame(width: 38, height: 38)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}