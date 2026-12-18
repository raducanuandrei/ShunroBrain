import SwiftUI
import UIKit

struct DailyResultsView: View {
    let record: DailyRecord
    let streakCount: Int
    let deltaVsYesterday: Int?
    let onRetryDaily: () -> Void
    let onDone: () -> Void

    @Environment(LanguageManager.self) private var languageManager
    @State private var renderedShareImage: Image? = nil
    @State private var toastMessage: String? = nil

    private var lang: AppLanguage { languageManager.current }

    private var headerTitle: String {
        let dateStr = ShunroDateKey.shortLabel(for: record.completedAt, lang: lang)
        return "\(L10n.t(.dailyRitualComplete, lang)) · \(dateStr)"
    }

    private var shareMessage: String {
        L10n.f(.shareMessageFormat, lang, max(1, streakCount), record.brainIndex)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                ShunroLogoMark(size: 22)
                Text(headerTitle)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(ShunroColor.sumi)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer()
                Button {
                    HapticsEngine.tap()
                    onDone()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ShunroColor.sumi)
                        .frame(width: 40, height: 40)
                }
            }
            .padding(.horizontal, ShunroSpacing.lg)
            .padding(.top, 8)

            ScrollView(showsIndicators: false) {
                VStack(spacing: ShunroSpacing.lg) {
                    ShareableDailyCard(
                        record: record,
                        streakCount: streakCount,
                        deltaVsYesterday: deltaVsYesterday,
                        lang: lang
                    )
                    .padding(.top, 8)

                    VStack(spacing: 12) {
                        if let renderedShareImage {
                            ShareLink(
                                item: renderedShareImage,
                                subject: Text("SHUNRO"),
                                message: Text(shareMessage),
                                preview: SharePreview(shareMessage, image: renderedShareImage)
                            ) {
                                HStack(spacing: 8) {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 15, weight: .semibold))
                                    Text(L10n.t(.shareDailyCard, lang))
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                }
                                .foregroundStyle(Color.white)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 54)
                                .background(ShunroColor.vermilion)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(ShunroPressButtonStyle())
                        } else {
                            ShareLink(item: shareMessage) {
                                HStack(spacing: 8) {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 15, weight: .semibold))
                                    Text(L10n.t(.shareDailyCard, lang))
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                }
                                .foregroundStyle(Color.white)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 54)
                                .background(ShunroColor.vermilion)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(ShunroPressButtonStyle())
                        }

                        ShunroSecondaryButton(
                            title: L10n.t(.rewardedRetryDailyCTA, lang),
                            systemImage: "play.fill"
                        ) {
                            triggerRetryAd()
                        }

                        if let toastMessage {
                            Text(toastMessage)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(ShunroColor.muted)
                        }

                        Button {
                            HapticsEngine.tap()
                            onDone()
                        } label: {
                            Text(L10n.t(.backToToday, lang))
                                .font(.system(size: 15, weight: .medium, design: .rounded))
                                .foregroundStyle(ShunroColor.muted)
                                .padding(.vertical, 8)
                        }
                    }
                }
                .padding(.horizontal, ShunroSpacing.lg)
                .padding(.bottom, ShunroSpacing.lg)
            }

            AdaptiveBannerContainer()
        }
        .background(ShunroColor.washi.ignoresSafeArea())
        .onAppear {
            ZenSoundEngine.shared.playRitualChime()
            renderCardSnapshot()
        }
    }

    @MainActor
    private func renderCardSnapshot() {
        let card = ShareableDailyCard(
            record: record,
            streakCount: streakCount,
            deltaVsYesterday: deltaVsYesterday,
            lang: lang
        )
        .padding(20)
        .background(ShunroColor.washi)
        .frame(width: 360)

        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        if let uiImage = renderer.uiImage {
            renderedShareImage = Image(uiImage: uiImage)
        }
    }

    private func triggerRetryAd() {
        AdMobManager.shared.showRewarded(
            onEarned: {
                onRetryDaily()
            },
            onUnavailable: {
                toastMessage = L10n.t(.adNotReadyFallback, lang)
                onRetryDaily()
            }
        )
    }
}
