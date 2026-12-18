import SwiftUI

struct SpeedMathView: View {
    let seed: UInt64
    let roundLabel: String?
    let onFinish: (GameOutcome) -> Void
    let onExit: () -> Void

    @Environment(LanguageManager.self) private var languageManager

    private struct MathQuestion {
        let expression: String
        let correct: Int
        let options: [Int]
    }

    @State private var rng: SeededGenerator
    @State private var question: MathQuestion = MathQuestion(expression: "7 + 5", correct: 12, options: [11, 12, 14])
    @State private var score: Int = 0
    @State private var streak: Int = 0
    @State private var solvedCount: Int = 0
    @State private var timeRemaining: Int = 45
    @State private var isPausedForAd: Bool = false
    @State private var bonusTimeUsed: Bool = false
    @State private var flashState: Bool? = nil
    @State private var isFinished: Bool = false
    @State private var toastMessage: String? = nil

    // Short per-question countdown bar (4.5s -> 2.8s as speed increases)
    @State private var questionDuration: Double = 4.5
    @State private var questionTimeLeft: Double = 4.5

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

    private var questionFraction: CGFloat {
        guard questionDuration > 0 else { return 0 }
        return CGFloat(min(max(questionTimeLeft / questionDuration, 0), 1))
    }

    var body: some View {
        VStack(spacing: 0) {
            GameTopHeader(
                roundIndex: roundLabel == nil ? nil : 2,
                subtitle: roundLabel ?? GameType.speedMath.title(lang),
                timeRemaining: timeRemaining,
                onExit: onExit
            )

            HStack {
                Text("\(L10n.t(.scoreLabel, lang)) \(score)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(ShunroColor.sumi)

                Spacer()

                if streak >= 2 {
                    Text(L10n.f(.comboFormat, lang, streak))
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
                // Short per-equation countdown bar
                VStack(spacing: 4) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(ShunroColor.surfaceSubtle)
                                .frame(height: 6)
                            Capsule()
                                .fill(questionFraction < 0.32 ? ShunroColor.vermilion : ShunroColor.sage)
                                .frame(width: geo.size.width * questionFraction, height: 6)
                                .animation(.linear(duration: 0.05), value: questionFraction)
                        }
                    }
                    .frame(height: 6)

                    HStack {
                        Spacer()
                        Text(String(format: "%.1fs", max(0, questionTimeLeft)))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(questionFraction < 0.32 ? ShunroColor.vermilion : ShunroColor.muted)
                    }
                }
                .padding(.horizontal, ShunroSpacing.lg)

                ShunroCard(padding: 28, cornerRadius: ShunroRadius.lg) {
                    VStack(spacing: 14) {
                        Text(L10n.t(.mathPromptHint, lang))
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(ShunroColor.muted)

                        Text(question.expression)
                            .font(.system(size: 46, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(cardTextColor)
                            .contentTransition(.numericText())
                            .animation(.easeOut(duration: 0.12), value: question.expression)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: ShunroRadius.lg, style: .continuous)
                        .stroke(cardBorderColor, lineWidth: flashState == nil ? 0 : 2)
                )
                .padding(.horizontal, ShunroSpacing.lg)
            }

            Spacer()

            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    ForEach(question.options, id: \.self) { option in
                        Button {
                            submit(option)
                        } label: {
                            Text("\(option)")
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(ShunroColor.sumi)
                                .frame(maxWidth: .infinity)
                                .frame(height: 68)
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

                if !bonusTimeUsed && timeRemaining <= 15 && !isFinished {
                    ShunroSecondaryButton(
                        title: L10n.t(.rewardedTimeCTA, lang),
                        systemImage: "play.circle.fill"
                    ) {
                        triggerBonusTimeAd()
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
        .onAppear { nextQuestion() }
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
            guard !isPausedForAd, !isFinished, flashState == nil else { return }
            if questionTimeLeft > 0 {
                questionTimeLeft = max(0, questionTimeLeft - 0.05)
                if questionTimeLeft <= 0 {
                    handleQuestionTimeout()
                }
            }
        }
    }

    private var cardTextColor: Color {
        if flashState == true { return ShunroColor.sage }
        if flashState == false { return ShunroColor.vermilion }
        return ShunroColor.sumi
    }

    private var cardBorderColor: Color {
        if flashState == true { return ShunroColor.sage }
        if flashState == false { return ShunroColor.vermilion }
        return .clear
    }

    private func handleQuestionTimeout() {
        streak = 0
        score = max(0, score - 15)
        flashState = false
        HapticsEngine.error()
        ZenSoundEngine.shared.playSoftError()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            flashState = nil
            nextQuestion()
        }
    }

    private func submit(_ answer: Int) {
        guard !isFinished, flashState == nil else { return }
        if answer == question.correct {
            streak += 1
            solvedCount += 1
            let multiplier = min(4, 1 + (streak / 4))
            let speedBonus = Int(questionFraction * 15.0)
            score += (40 * multiplier) + speedBonus
            flashState = true
            HapticsEngine.tap()
            ZenSoundEngine.shared.playWoodTap()
        } else {
            streak = 0
            score = max(0, score - 20)
            flashState = false
            HapticsEngine.error()
            ZenSoundEngine.shared.playSoftError()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            flashState = nil
            nextQuestion()
        }
    }

    private func nextQuestion() {
        let tier = min(3, solvedCount / 6)
        let opPick = Int(rng.next() % UInt64(tier >= 1 ? 3 : 2))

        let a: Int
        let b: Int
        let correct: Int
        let symbol: String

        switch opPick {
        case 0:
            let ceiling = tier == 0 ? 18 : (tier == 1 ? 38 : 65)
            a = Int(rng.next() % UInt64(ceiling)) + 4
            b = Int(rng.next() % UInt64(ceiling)) + 3
            correct = a + b
            symbol = "+"
        case 1:
            let ceiling = tier == 0 ? 22 : (tier == 1 ? 48 : 80)
            let x = Int(rng.next() % UInt64(ceiling)) + 8
            let y = Int(rng.next() % UInt64(ceiling)) + 3
            a = max(x, y)
            b = min(x, y)
            correct = a - b
            symbol = "−"
        default:
            let maxA = tier >= 2 ? 14 : 11
            a = Int(rng.next() % UInt64(maxA - 2)) + 3
            b = Int(rng.next() % 8) + 2
            correct = a * b
            symbol = "×"
        }

        let offsets = [-10, -4, -3, -2, -1, 1, 2, 3, 4, 10]
        var optionSet: Set<Int> = [correct]
        var attempts = 0
        while optionSet.count < 3 && attempts < 30 {
            attempts += 1
            let delta = offsets[Int(rng.next() % UInt64(offsets.count))]
            let candidate = correct + delta
            if candidate >= 0 {
                optionSet.insert(candidate)
            }
        }
        var sorted = Array(optionSet)
        for i in stride(from: sorted.count - 1, through: 1, by: -1) {
            let j = Int(rng.next() % UInt64(i + 1))
            sorted.swapAt(i, j)
        }

        question = MathQuestion(expression: "\(a) \(symbol) \(b)", correct: correct, options: sorted)
        questionDuration = max(2.8, 4.5 - (Double(tier) * 0.45) - (Double(min(streak, 8)) * 0.05))
        questionTimeLeft = questionDuration
    }

    private func triggerBonusTimeAd() {
        isPausedForAd = true
        AdMobManager.shared.showRewarded(
            onEarned: {
                isPausedForAd = false
                bonusTimeUsed = true
                timeRemaining += 15
                questionTimeLeft = questionDuration
                HapticsEngine.success()
            },
            onUnavailable: {
                isPausedForAd = false
                bonusTimeUsed = true
                timeRemaining += 15
                questionTimeLeft = questionDuration
                toastMessage = L10n.t(.adNotReadyFallback, lang)
            }
        )
    }

    private func finishGame() {
        guard !isFinished else { return }
        isFinished = true
        let normalized = min(250, max(35, Int(Double(score) / 5.2)))
        onFinish(GameOutcome(gameType: .speedMath, rawMetric: score, normalizedScore: normalized))
    }
}
