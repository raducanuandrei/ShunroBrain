import SwiftUI
import UIKit

@MainActor
enum HapticsEngine {
    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: "shunro_haptics_enabled") as? Bool ?? true
    }

    static func tap() {
        guard isEnabled else { return }
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.impactOccurred()
    }

    static func medium() {
        guard isEnabled else { return }
        let gen = UIImpactFeedbackGenerator(style: .medium)
        gen.impactOccurred()
    }

    static func success() {
        guard isEnabled else { return }
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.success)
    }

    static func error() {
        guard isEnabled else { return }
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.error)
    }
}

struct ShunroCard<Content: View>: View {
    var padding: CGFloat = ShunroSpacing.lg
    var cornerRadius: CGFloat = ShunroRadius.lg
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(ShunroColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(ShunroColor.hairline, lineWidth: 1)
            )
    }
}

struct ShunroPrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var trailingImage: String? = nil
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            HapticsEngine.medium()
            action()
        } label: {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                if let trailingImage {
                    Image(systemName: trailingImage)
                        .font(.system(size: 14, weight: .semibold))
                }
            }
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 54)
            .padding(.horizontal, ShunroSpacing.md)
            .background(isDisabled ? ShunroColor.muted.opacity(0.4) : ShunroColor.vermilion)
            .clipShape(Capsule())
        }
        .buttonStyle(ShunroPressButtonStyle())
        .disabled(isDisabled)
    }
}

struct ShunroSecondaryButton: View {
    let title: String
    var systemImage: String? = nil
    var accentColor: Color = ShunroColor.sumi
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            HapticsEngine.tap()
            action()
        } label: {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .tint(accentColor)
                        .scaleEffect(0.85)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ShunroColor.vermilion)
                }
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(accentColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 50)
            .padding(.horizontal, ShunroSpacing.md)
            .background(ShunroColor.surface)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(ShunroColor.hairline, lineWidth: 1.2)
            )
        }
        .buttonStyle(ShunroPressButtonStyle())
        .disabled(isLoading)
    }
}

struct ShunroPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct ShunroLogoMark: View {
    var size: CGFloat = 24

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .stroke(ShunroColor.vermilion, lineWidth: size * 0.1)
                .frame(width: size, height: size)
            Image(systemName: "brain.head.profile")
                .font(.system(size: size * 0.52, weight: .semibold))
                .foregroundStyle(ShunroColor.vermilion)
        }
    }
}

struct HankoStampBadge: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .tracking(0.8)
            .foregroundStyle(ShunroColor.vermilion)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(ShunroColor.vermilionTint.opacity(0.6))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(ShunroColor.vermilion, lineWidth: 1.2)
            )
    }
}

struct BrainIndexRing: View {
    let score: Int
    let delta: Int?
    let indexLabel: String
    let deltaText: String?
    var diameter: CGFloat = 176

    private var progress: Double {
        min(max(Double(score) / 1000.0, 0.06), 1.0)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(ShunroColor.surfaceSubtle, lineWidth: 11)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    ShunroColor.vermilion,
                    style: StrokeStyle(lineWidth: 11, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.65, dampingFraction: 0.8), value: progress)

            VStack(spacing: 4) {
                Text(indexLabel.uppercased())
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .tracking(1.0)
                    .foregroundStyle(ShunroColor.muted)

                Text("\(score)")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(ShunroColor.sumi)
                    .contentTransition(.numericText())

                if let deltaText, let delta {
                    Text(deltaText)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(delta >= 0 ? ShunroColor.sage : ShunroColor.vermilion)
                }
            }
        }
        .frame(width: diameter, height: diameter)
    }
}
