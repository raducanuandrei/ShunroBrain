import SwiftUI

struct GameTopHeader: View {
    let roundIndex: Int? // 1..4 for Daily Workout, nil for Practice
    let subtitle: String
    let timeRemaining: Int?
    var rightLabel: String? = nil
    let onExit: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button {
                HapticsEngine.tap()
                onExit()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ShunroColor.sumi)
                    .frame(width: 40, height: 40)
            }
            .accessibilityLabel("Close")

            Spacer()

            VStack(spacing: 5) {
                if let roundIndex {
                    HStack(spacing: 5) {
                        ForEach(1...4, id: \.self) { step in
                            Capsule()
                                .fill(step <= roundIndex ? ShunroColor.vermilion : ShunroColor.hairline)
                                .frame(width: 34, height: 4)
                        }
                    }
                }
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(ShunroColor.muted)
                    .lineLimit(1)
            }

            Spacer()

            if let timeRemaining {
                Text(String(format: "00:%02d", timeRemaining))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(timeRemaining <= 10 ? ShunroColor.vermilion : ShunroColor.sumi)
                    .frame(minWidth: 52, alignment: .trailing)
            } else if let rightLabel {
                Text(rightLabel)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(ShunroColor.sumi)
                    .frame(minWidth: 52, alignment: .trailing)
            } else {
                Spacer().frame(width: 40)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }
}

/// Runs the 4-round Daily Workout sequence with clean transition cards and natural mid-workout interstitial pacing.
struct DailyWorkoutFlowView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(ShunroStore.self) private var store

    let onDismiss: () -> Void

    @State private var currentRoundIndex: Int = 0
    @State private var outcomes: [GameOutcome] = []
    @State private var completedRecord: DailyRecord? = nil
    @State private var sessionRunID: UUID = UUID()

    private let sequence: [GameType] = [.memoryMatrix, .speedMath, .colorTrap, .reflexPulse]

    private var lang: AppLanguage { languageManager.current }

    var body: some View {
        Group {
            if let record = completedRecord {
                DailyResultsView(
                    record: record,
                    streakCount: store.currentStreak,
                    deltaVsYesterday: store.brainIndexDelta,
                    onRetryDaily: {
                        restartDailySession()
                    },
                    onDone: onDismiss
                )
            } else {
                activeGameView
                    .id("\(sessionRunID.uuidString)-\(currentRoundIndex)")
            }
        }
        .background(ShunroColor.washi.ignoresSafeArea())
    }

    @ViewBuilder
    private var activeGameView: some View {
        let game = sequence[currentRoundIndex]
        let seed = SeededGenerator.dailySeed(for: Date(), game: game)
        let label = L10n.f(.roundOfFormat, lang, currentRoundIndex + 1, game.title(lang))

        switch game {
        case .memoryMatrix:
            MemoryMatrixView(seed: seed, roundLabel: label, onFinish: handleRoundFinished, onExit: onDismiss)
        case .speedMath:
            SpeedMathView(seed: seed, roundLabel: label, onFinish: handleRoundFinished, onExit: onDismiss)
        case .colorTrap:
            ColorTrapView(seed: seed, roundLabel: label, onFinish: handleRoundFinished, onExit: onDismiss)
        case .reflexPulse:
            ReflexPulseView(seed: seed, roundLabel: label, onFinish: handleRoundFinished, onExit: onDismiss)
        }
    }

    private func handleRoundFinished(_ outcome: GameOutcome) {
        outcomes.append(outcome)

        if currentRoundIndex + 1 < sequence.count {
            let nextIndex = currentRoundIndex + 1
            // Natural interstitial pacing: after completing Round 2 (halfway checkpoint)
            if nextIndex == 2 {
                AdMobManager.shared.showInterstitialIfEligible {
                    currentRoundIndex = nextIndex
                }
            } else {
                currentRoundIndex = nextIndex
            }
        } else {
            let record = store.saveDailyWorkout(outcomes: outcomes)
            AdMobManager.shared.showInterstitialIfEligible {
                completedRecord = record
            }
        }
    }

    private func restartDailySession() {
        outcomes = []
        currentRoundIndex = 0
        completedRecord = nil
        sessionRunID = UUID()
    }
}

/// Runs a single standalone Practice game with randomized seed + clean result summary.
struct PracticeSessionView: View {
    let gameType: GameType
    let onDismiss: () -> Void

    @Environment(LanguageManager.self) private var languageManager
    @Environment(ShunroStore.self) private var store

    @State private var seed: UInt64 = UInt64.random(in: 1...UInt64.max)
    @State private var finishedOutcome: GameOutcome? = nil

    private var lang: AppLanguage { languageManager.current }

    var body: some View {
        Group {
            if let outcome = finishedOutcome {
                practiceSummary(outcome)
            } else {
                activePracticeGame
                    .id(seed)
            }
        }
        .background(ShunroColor.washi.ignoresSafeArea())
    }

    @ViewBuilder
    private var activePracticeGame: some View {
        switch gameType {
        case .memoryMatrix:
            MemoryMatrixView(seed: seed, roundLabel: nil, onFinish: handleFinish, onExit: onDismiss)
        case .speedMath:
            SpeedMathView(seed: seed, roundLabel: nil, onFinish: handleFinish, onExit: onDismiss)
        case .colorTrap:
            ColorTrapView(seed: seed, roundLabel: nil, onFinish: handleFinish, onExit: onDismiss)
        case .reflexPulse:
            ReflexPulseView(seed: seed, roundLabel: nil, onFinish: handleFinish, onExit: onDismiss)
        }
    }

    private func practiceSummary(_ outcome: GameOutcome) -> some View {
        VStack(spacing: ShunroSpacing.lg) {
            HStack {
                ShunroLogoMark(size: 22)
                Text(gameType.title(lang))
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(ShunroColor.sumi)
                Spacer()
                Button {
                    onDismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ShunroColor.sumi)
                        .frame(width: 40, height: 40)
                }
            }
            .padding(.horizontal, ShunroSpacing.lg)
            .padding(.top, ShunroSpacing.md)

            Spacer()

            ShunroCard(padding: 28) {
                VStack(spacing: 14) {
                    Image(systemName: gameType.systemImage)
                        .font(.system(size: 32, weight: .semibold))
                        .foregroundStyle(gameType.accentColor)
                        .frame(width: 60, height: 60)
                        .background(gameType.tintBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    Text(L10n.t(.roundComplete, lang))
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(ShunroColor.muted)

                    Text(outcome.formattedMetric(lang))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(ShunroColor.sumi)

                    Text(L10n.f(.bestPrefix, lang, store.personalBestString(for: gameType, lang: lang)))
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(ShunroColor.sage)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(ShunroColor.sageTint)
                        .clipShape(Capsule())
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, ShunroSpacing.lg)

            Spacer()

            VStack(spacing: 10) {
                if store.canStartPracticeWithoutAd {
                    ShunroPrimaryButton(title: L10n.t(.startPractice, lang), trailingImage: "arrow.clockwise") {
                        store.consumePracticeRunIfNeeded()
                        finishedOutcome = nil
                        seed = UInt64.random(in: 1...UInt64.max)
                    }
                } else {
                    ShunroPrimaryButton(title: L10n.t(.watchAdUnlockUnlimited, lang), systemImage: "play.circle.fill") {
                        AdMobManager.shared.showRewarded(
                            onEarned: {
                                store.grantUnlimitedPractice24Hours()
                                finishedOutcome = nil
                                seed = UInt64.random(in: 1...UInt64.max)
                            },
                            onUnavailable: {
                                store.grantUnlimitedPractice24Hours()
                                finishedOutcome = nil
                                seed = UInt64.random(in: 1...UInt64.max)
                            }
                        )
                    }
                }

                Button(L10n.t(.backToToday, lang)) {
                    onDismiss()
                }
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(ShunroColor.muted)
                .padding(.vertical, 8)
            }
            .padding(.horizontal, ShunroSpacing.lg)

            AdaptiveBannerContainer()
        }
    }

    private func handleFinish(_ outcome: GameOutcome) {
        store.recordPracticeOutcome(outcome)
        AdMobManager.shared.showInterstitialIfEligible {
            finishedOutcome = outcome
        }
    }
}
