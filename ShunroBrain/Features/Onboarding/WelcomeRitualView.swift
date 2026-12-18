import SwiftUI

/// Calm 1-screen first-launch ritual welcome (zero signup, zero friction, 4-language switcher upfront).
struct WelcomeRitualView: View {
    @Environment(LanguageManager.self) private var languageManager
    let onBegin: () -> Void

    private var lang: AppLanguage { languageManager.current }

    var body: some View {
        VStack(spacing: 0) {
            // Instant 4-language switcher bar
            HStack(spacing: 6) {
                ForEach(AppLanguage.allCases) { option in
                    let selected = languageManager.current == option
                    Button {
                        HapticsEngine.tap()
                        ZenSoundEngine.shared.playWoodTap()
                        languageManager.current = option
                    } label: {
                        Text(option.shortBadge)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(selected ? Color.white : ShunroColor.muted)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(selected ? ShunroColor.sumi : ShunroColor.surface)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(selected ? Color.clear : ShunroColor.hairline, lineWidth: 1)
                            )
                    }
                    .buttonStyle(ShunroPressButtonStyle())
                }
            }
            .padding(.top, 20)

            Spacer()

            VStack(spacing: 16) {
                ShunroLogoMark(size: 58)

                VStack(spacing: 6) {
                    Text("SHUNRO")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .tracking(1.6)
                        .foregroundStyle(ShunroColor.sumi)

                    Text(L10n.t(.welcomeSubtitle, lang))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(ShunroColor.muted)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, ShunroSpacing.xl)

            Spacer()

            ShunroCard(padding: 20, cornerRadius: ShunroRadius.lg) {
                VStack(alignment: .leading, spacing: 18) {
                    pillarRow(
                        icon: "timer",
                        tint: ShunroColor.vermilion,
                        title: L10n.t(.welcomePillar1Title, lang),
                        subtitle: L10n.t(.welcomePillar1Body, lang)
                    )
                    Divider().overlay(ShunroColor.hairline)
                    pillarRow(
                        icon: "waveform",
                        tint: ShunroColor.indigo,
                        title: L10n.t(.welcomePillar2Title, lang),
                        subtitle: L10n.t(.welcomePillar2Body, lang)
                    )
                    Divider().overlay(ShunroColor.hairline)
                    pillarRow(
                        icon: "wifi.slash",
                        tint: ShunroColor.sage,
                        title: L10n.t(.welcomePillar3Title, lang),
                        subtitle: L10n.t(.welcomePillar3Body, lang)
                    )
                }
            }
            .padding(.horizontal, ShunroSpacing.lg)

            Spacer()

            VStack(spacing: 10) {
                ShunroPrimaryButton(
                    title: L10n.t(.welcomeBeginCTA, lang),
                    trailingImage: "arrow.right"
                ) {
                    ZenSoundEngine.shared.playRitualChime()
                    onBegin()
                }

                Text(L10n.t(.freeNoSubscription, lang))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(ShunroColor.subtleText)
            }
            .padding(.horizontal, ShunroSpacing.lg)
            .padding(.bottom, 28)
        }
        .background(ShunroColor.washi.ignoresSafeArea())
    }

    private func pillarRow(icon: String, tint: Color, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(ShunroColor.washi)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(ShunroColor.hairline, lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(ShunroColor.sumi)
                Text(subtitle)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundStyle(ShunroColor.muted)
            }
        }
    }
}
