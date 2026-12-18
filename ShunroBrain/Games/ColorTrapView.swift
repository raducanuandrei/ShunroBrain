import SwiftUI

struct ColorTrapView: View {
    let seed: UInt64
    let roundLabel: String?
    let onFinish: (GameOutcome) -> Void
    let onExit: () -> Void

    @Environment(LanguageManager.self) private var languageManager

    private enum InkChoice: Int, CaseIterable, Identifiable {
        case red = 0
        case blue = 1
        case green = 2
        case ochre = 3

        var id: Int { rawValue }

        var color: Color {
            switch self {
            case .red: return ShunroColor.vermilion
            case .blue: return ShunroColor.indigo
            case .green: return ShunroColor.sage
            case .ochre: return ShunroColor.ochre
            }
        }

        func label(_ lang: AppLanguage) -> String {
            switch self {
            case .red: return L10n.t(.colorRed, lang)
            case .blue: return L10n.t(.colorBlue, lang)
            case .green: return L10n.t(.colorGreen, lang)
            case .ochre: return L10n.t(.colorOchre, lang)
            }
        }
    }

    @State private var rng: SeededGenerator
    @State private var wordMeaning: InkChoice = .blue
    @State private var inkColor: InkChoice = .red
    @State private var score: Int = 0
    @State private var combo: Int = 0
    @State private var correctAnswers: Int = 0
    @State private var totalAnswers: Int = 0
    @State private var timeRemaining: Int = 45
    @State private var isPausedForAd: Bool = false
    @State private var bonusUsed: Bool = false
    @State private var lastWasCorrect: Bool? = nil
    @State private var isFinished: Bool = false
    @State private var toastMessage: String? = nil

    // Short per-card countdown bar (3.8s -> 2.1s as combo climbs)
    @State private var cardDuration: Double = 3.8
    @State private var cardTimeLeft: Double = 3.8

    private let secondTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let tickTimer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()

    init(seed: UInt64, roundLabel: String?, onFinish: @escaping (GameOutcome) -> Void, onExit: @escaping () -> Void) {
        self.seed = seed
        self.roundLabel = roundLabel
        self.onFinish = onFinish
        self.onExit = onExit
        _rng = State(initialValue: SeededGenerator(seed: seed))
    }

    private var lang: AppLanguage { languageManager.current }

    private var cardFraction: CGFloat {
        guard cardDuration > 0 else { return 0 }
        return CGFloat(min(max(cardTimeLeft / cardDuration, 0), 1))
    }

    var body: some View {
        VStack(spacing: 0) {
            GameTopHeader(
                roundIndex: roundLabel == nil ? nil : 3,
                subtitle: roundLabel ?? GameType.colorTrap.title(lang),
                timeRemaining: timeRemaining,
                onExit: onExit
            )

            HStack {
                Text("\(L10n.t(.scoreLabel, lang)) \(score)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(ShunroColor.sumi)

                Spacer()

                if combo >= 2 {
                    Text(L10n.f(.comboFormat, lang, combo))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(ShunroColor.sage)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(ShunroColor.sageTint)
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, ShunroSpacing.lg)
            .padding(.top, ShunroSpacing.sm)

            Spacer()

            VStack(spacing: 12) {
                // Short per-card countdown bar
                VStack(spacing: 4) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(ShunroColor.surfaceSubtle)
                                .frame(height: 6)
                            Capsule()
                                .fill(cardFraction < 0.32 ? ShunroColor.vermilion : ShunroColor.ochre)
                                .frame(width: geo.size.width * cardFraction, height: 6)
                                .animation(.linear(duration: 0.05), value: cardFraction)
                        }
                    }
                    .frame(height: 6)

                    HStack {
                        Spacer()
                        Text(String(format: "%.1fs", max(0, cardTimeLeft)))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(cardFraction < 0.32 ? ShunroColor.vermilion : ShunroColor.muted)
                    }
                }
                .padding(.horizontal, ShunroSpacing.lg)

                ShunroCard(padding: 28, cornerRadius: ShunroRadius.lg) {
                    VStack(spacing: 18) {
                        Text(L10n.t(.stroopInstruction, lang))
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(ShunroColor.muted)
                            .multilineTextAlignment(.center)

                        Text(wordMeaning.label(lang))
                            .font(.system(size: 52, weight: .heavy, design: .rounded))
                            .foregroundStyle(inkColor.color)
                            .id("\(wordMeaning.rawValue)-\(inkColor.rawValue)-\(totalAnswers)")
                            .transition(.scale(scale: 0.94).combined(with: .opacity))
                            .animation(.easeOut(duration: 0.14), value: totalAnswers)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 26)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: ShunroRadius.lg, style: .continuous)
                        .stroke(flashBorderColor, lineWidth: lastWasCorrect == nil ? 0 : 2)
                )
                .padding(.horizontal, ShunroSpacing.lg)
            }

            Spacer()

            VStack(spacing: 12) {
                let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(InkChoice.allCases) { choice in
                        Button {
                            handlePick(choice)
                        } label: {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(choice.color)
                                    .frame(width: 22, height: 22)

                                Text(choice.label(lang))
                                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                                    .foregroundStyle(ShunroColor.sumi)

                                Spacer()
                            }
                            .padding(.horizontal, 18)
                            .frame(height: 60)
                            .background(ShunroColor.surface)
                            .clipShape(RoundedRectangle(cornerRadius: ShunroRadius.md, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: ShunroRadius.md, style: .continuous)
                                    .stroke(ShunroColor.hairline, lineWidth: 1.2)
                            )
                        }
                        .buttonStyle(ShunroPressButtonStyle())
                    }
                }
                .padding(.horizontal, ShunroSpacing.lg)

                if let toastMessage {
                    Text(toastMessage)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(ShunroColor.muted)
                }

                if !bonusUsed && timeRemaining <= 15 && !isFinished {
                    ShunroSecondaryButton(
                        title: L10n.t(.rewardedSecondChanceCTA, lang),
                        systemImage: "play.circle.fill"
                    ) {
                        triggerBoostAd()
                    }
                    .padding(.horizontal, ShunroSpacing.lg)
                    .padding(.top, 4)
                } else {
                    Spacer().frame(height: 54)
                }
            }
            .padding(.bottom, ShunroSpacing.lg)
        }
        .background(ShunroColor.washi.ignoresSafeArea())
        .onAppear { nextPrompt() }
        .onReceive(secondTimer) { _ in
            guard !isPausedForAd, !isFinished else { return }
            if timeRemaining > 0 {
                timeRemaining -= 1
                if timeRemaining == 0 {
                    finishGame()
                }
            }
        }
        .onReceive(tickTimer) { _ in
            guard !isPausedForAd, !isFinished, lastWasCorrect == nil else { return }
            if cardTimeLeft > 0 {
                cardTimeLeft = max(0, cardTimeLeft - 0.05)
                if cardTimeLeft <= 0 {
                    handleCardTimeout()
                }
            }
        }
    }

    private var flashBorderColor: Color {
        if lastWasCorrect == true { return ShunroColor.sage }
        if lastWasCorrect == false { return ShunroColor.vermilion }
        return .clear
    }

    private func handleCardTimeout() {
        totalAnswers += 1
        combo = 0
        score = max(0, score - 15)
        lastWasCorrect = false
        HapticsEngine.error()
        ZenSoundEngine.shared.playSoftError()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            lastWasCorrect = nil
            nextPrompt()
        }
    }

    private func handlePick(_ choice: InkChoice) {
        guard !isFinished, lastWasCorrect == nil else { return }
        totalAnswers += 1
        if choice == inkColor {
            correctAnswers += 1
            combo += 1
            let speedBonus = Int(cardFraction * 12.0)
            score += 35 + min(30, combo * 5) + speedBonus
            lastWasCorrect = true
            HapticsEngine.tap()
            ZenSoundEngine.shared.playWoodTap()
        } else {
            combo = 0
            score = max(0, score - 15)
            lastWasCorrect = false
            HapticsEngine.error()
            ZenSoundEngine.shared.playSoftError()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            lastWasCorrect = nil
            nextPrompt()
        }
    }

    private func nextPrompt() {
        let all = InkChoice.allCases
        let nextInk = all[Int(rng.next() % UInt64(all.count))]
        let isTrap = (rng.next() % 10) < 8
        let nextWord: InkChoice
        if isTrap {
            let others = all.filter { $0 != nextInk }
            nextWord = others[Int(rng.next() % UInt64(others.count))]
        } else {
            nextWord = nextInk
        }
        inkColor = nextInk
        wordMeaning = nextWord
        cardDuration = max(2.1, 3.8 - Double(min(combo, 12)) * 0.13)
        cardTimeLeft = cardDuration
    }

    private func triggerBoostAd() {
        isPausedForAd = true
        AdMobManager.shared.showRewarded(
            onEarned: {
                isPausedForAd = false
                bonusUsed = true
                timeRemaining += 15
                cardTimeLeft = cardDuration
                HapticsEngine.success()
            },
            onUnavailable: {
                isPausedForAd = false
                bonusUsed = true
                timeRemaining += 15
                cardTimeLeft = cardDuration
                toastMessage = L10n.t(.adNotReadyFallback, lang)
            }
        )
    }

    private func finishGame() {
        guard !isFinished else { return }
        isFinished = true
        let accuracy = totalAnswers > 0 ? Int((Double(correctAnswers) / Double(totalAnswers)) * 100.0) : 0
        let volumeScore = min(130, correctAnswers * 5)
        let accScore = Int(Double(accuracy) * 1.2)
        let normalized = min(250, max(35, volumeScore + accScore))
        onFinish(GameOutcome(gameType: .colorTrap, rawMetric: accuracy, normalizedScore: normalized))
    }
}
