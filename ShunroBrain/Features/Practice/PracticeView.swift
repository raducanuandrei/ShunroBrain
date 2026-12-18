import SwiftUI

struct PracticeView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(ShunroStore.self) private var store

    let onSelectGame: (GameType) -> Void

    @State private var toastMessage: String? = nil

    private var lang: AppLanguage { languageManager.current }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: ShunroSpacing.lg) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.t(.practiceTitle, lang))
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(ShunroColor.sumi)

                    Text(L10n.t(.practiceSubtitle, lang))
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundStyle(ShunroColor.muted)
                }

                quotaBannerCard

                if let toastMessage {
                    Text(toastMessage)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(ShunroColor.sage)
                }

                VStack(spacing: 12) {
                    ForEach(GameType.allCases) { game in
                        practiceRow(game)
                    }
                }
            }
            .padding(.horizontal, ShunroSpacing.lg)
            .padding(.top, ShunroSpacing.md)
            .padding(.bottom, ShunroSpacing.lg)
        }
        .background(ShunroColor.washi)
    }

    private var quotaBannerCard: some View {
        ShunroCard(padding: 16, cornerRadius: ShunroRadius.md) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: store.isUnlimitedPracticeActive ? "infinity" : "sparkles")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(store.isUnlimitedPracticeActive ? ShunroColor.sage : ShunroColor.vermilion)

                    if store.isUnlimitedPracticeActive {
                        Text(L10n.f(.unlimitedActiveFormat, lang, store.unlimitedHoursRemaining))
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(ShunroColor.sage)
                    } else {
                        Text(L10n.f(.freeRunsLeftFormat, lang, store.freePracticeRunsRemaining))
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(ShunroColor.sumi)
                    }
                    Spacer()
                }

                if !store.isUnlimitedPracticeActive {
                    ShunroSecondaryButton(
                        title: L10n.t(.watchAdUnlockUnlimited, lang),
                        systemImage: "play.circle.fill"
                    ) {
                        unlockUnlimitedViaAd()
                    }
                }
            }
        }
    }

    private func practiceRow(_ game: GameType) -> some View {
        ShunroCard(padding: 16, cornerRadius: ShunroRadius.md) {
            HStack(spacing: 14) {
                Image(systemName: game.systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(game.accentColor)
                    .frame(width: 48, height: 48)
                    .background(game.tintBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(game.title(lang))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(ShunroColor.sumi)

                    Text(game.description(lang))
                        .font(.system(size: 12, weight: .regular, design: .rounded))
                        .foregroundStyle(ShunroColor.muted)
                        .lineLimit(2)

                    Text(L10n.f(.bestPrefix, lang, store.personalBestString(for: game, lang: lang)))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(ShunroColor.indigo)
                        .padding(.top, 2)
                }

                Spacer()

                Button {
                    HapticsEngine.tap()
                    handleStartGame(game)
                } label: {
                    Text(L10n.t(.startPractice, lang))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(ShunroColor.sumi)
                        .clipShape(Capsule())
                }
                .buttonStyle(ShunroPressButtonStyle())
            }
        }
    }

    private func handleStartGame(_ game: GameType) {
        if store.canStartPracticeWithoutAd {
            store.consumePracticeRunIfNeeded()
            onSelectGame(game)
        } else {
            AdMobManager.shared.showRewarded(
                onEarned: {
                    store.grantUnlimitedPractice24Hours()
                    onSelectGame(game)
                },
                onUnavailable: {
                    toastMessage = L10n.t(.adNotReadyFallback, lang)
                    onSelectGame(game)
                }
            )
        }
    }

    private func unlockUnlimitedViaAd() {
        AdMobManager.shared.showRewarded(
            onEarned: {
                store.grantUnlimitedPractice24Hours()
                HapticsEngine.success()
            },
            onUnavailable: {
                store.grantUnlimitedPractice24Hours()
                toastMessage = L10n.t(.adNotReadyFallback, lang)
            }
        )
    }
}
