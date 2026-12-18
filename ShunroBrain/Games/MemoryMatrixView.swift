import SwiftUI

struct MemoryMatrixView: View {
    let seed: UInt64
    let roundLabel: String?
    let onFinish: (GameOutcome) -> Void
    let onExit: () -> Void

    @Environment(LanguageManager.self) private var languageManager

    private enum Phase {
        case showing
        case recalling
        case feedback(success: Bool)
        case finished
    }

    @State private var rng: SeededGenerator
    @State private var level: Int = 1
    @State private var maxLevelCleared: Int = 0
    @State private var score: Int = 0
    @State private var streak: Int = 0
    @State private var timeRemaining: Int = 45
    @State private var isPausedForAd: Bool = false
    @State private var hintUsedThisRound: Bool = false
    @State private var isPeekingHint: Bool = false

    @State private var gridSize: Int = 3
    @State private var targetSequence: [Int] = []
    @State private var revealedStepIndex: Int? = nil // 0..<targetSequence.count currently illuminated
    @State private var recalledOrder: [Int: Int] = [:] // tileIndex -> 1-based step number
    @State private var nextExpectedStep: Int = 0
    @State private var wrongTile: Int? = nil
    @State private var phase: Phase = .showing
    @State private var phaseTask: Task<Void, Never>? = nil
    @State private var toastMessage: String? = nil

    // Short per-level recall countdown bar (ticks every 0.05s)
    @State private var recallDuration: Double = 6.0
    @State private var recallTimeLeft: Double = 6.0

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

    private var statusPrompt: String {
        switch phase {
        case .showing:
            return L10n.t(.memoryWatchPattern, lang)
        case .recalling:
            return L10n.f(.memoryRecallTilesFormat, lang, targetSequence.count)
        case .feedback(let success):
            return success ? L10n.t(.memoryCorrect, lang) : L10n.t(.memoryWrong, lang)
        case .finished:
            return L10n.t(.timesUp, lang)
        }
    }

    private var recallFraction: CGFloat {
        guard recallDuration > 0 else { return 0 }
        return CGFloat(min(max(recallTimeLeft / recallDuration, 0), 1))
    }

    var body: some View {
        VStack(spacing: 0) {
            GameTopHeader(
                roundIndex: roundLabel == nil ? nil : 1,
                subtitle: roundLabel ?? GameType.memoryMatrix.title(lang),
                timeRemaining: timeRemaining,
                onExit: onExit
            )

            HStack {
                Text(L10n.f(.levelPrefix, lang, level))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(ShunroColor.sumi)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(ShunroColor.surface)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(ShunroColor.hairline, lineWidth: 1))

                Spacer()

                HStack(spacing: 8) {
                    Text("\(L10n.t(.scoreLabel, lang)) \(score)")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(ShunroColor.sumi)

                    if streak > 0 {
                        Text(L10n.f(.streakFormat, lang, streak))
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(ShunroColor.vermilion)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(ShunroColor.vermilionTint)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal, ShunroSpacing.lg)
            .padding(.top, ShunroSpacing.sm)

            Spacer()

            VStack(spacing: ShunroSpacing.md) {
                Text(statusPrompt)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(promptColor)
                    .animation(.easeInOut(duration: 0.18), value: statusPrompt)

                // Per-board short tension timer bar
                VStack(spacing: 6) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(ShunroColor.surfaceSubtle)
                                .frame(height: 6)
                            Capsule()
                                .fill(recallFraction < 0.3 ? ShunroColor.vermilion : ShunroColor.indigo)
                                .frame(width: geo.size.width * (isRecallingActive ? recallFraction : 1.0), height: 6)
                                .animation(.linear(duration: 0.05), value: recallFraction)
                        }
                    }
                    .frame(height: 6)
                    .opacity(isRecallingActive ? 1 : 0.25)

                    HStack {
                        Text("\(nextExpectedStep) / \(targetSequence.count)")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(ShunroColor.muted)
                        Spacer()
                        if isRecallingActive {
                            Text(String(format: "%.1fs", max(0, recallTimeLeft)))
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(recallFraction < 0.3 ? ShunroColor.vermilion : ShunroColor.muted)
                        }
                    }
                }
                .padding(.horizontal, ShunroSpacing.lg)

                ShunroCard(padding: 14, cornerRadius: ShunroRadius.lg) {
                    let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: gridSize)
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(0..<(gridSize * gridSize), id: \.self) { index in
                            tileView(index: index)
                        }
                    }
                }
                .padding(.horizontal, ShunroSpacing.lg)
            }

            Spacer()

            if let toastMessage {
                Text(toastMessage)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(ShunroColor.muted)
                    .padding(.bottom, 8)
            }

            if case .recalling = phase, !hintUsedThisRound {
                ShunroSecondaryButton(
                    title: L10n.t(.rewardedHintCTA, lang),
                    systemImage: "play.circle.fill"
                ) {
                    triggerRewardedHint()
                }
                .padding(.horizontal, ShunroSpacing.lg)
                .padding(.bottom, ShunroSpacing.lg)
            } else {
                Spacer().frame(height: 66)
            }
        }
        .background(ShunroColor.washi.ignoresSafeArea())
        .onAppear { startLevel(1) }
        .onDisappear { phaseTask?.cancel() }
        .onReceive(secondTimer) { _ in
            guard !isPausedForAd else { return }
            if case .finished = phase { return }
            if timeRemaining > 0 {
                timeRemaining -= 1
                if timeRemaining == 0 {
                    finishGame()
                }
            }
        }
        .onReceive(tickTimer) { _ in
            guard !isPausedForAd, isRecallingActive else { return }
            if recallTimeLeft > 0 {
                recallTimeLeft = max(0, recallTimeLeft - 0.05)
                if recallTimeLeft <= 0 {
                    handleLevelFailure(wrongIndex: nil)
                }
            }
        }
    }

    private var isRecallingActive: Bool {
        if case .recalling = phase, !isPeekingHint { return true }
        return false
    }

    private var promptColor: Color {
        switch phase {
        case .feedback(let success):
            return success ? ShunroColor.sage : ShunroColor.vermilion
        default:
            return ShunroColor.sumi
        }
    }

    @ViewBuilder
    private func tileView(index: Int) -> some View {
        let recalledStep = recalledOrder[index]
        let isWrong = wrongTile == index
        let isCurrentlyIlluminated: Bool = {
            guard let stepIdx = revealedStepIndex, stepIdx < targetSequence.count else { return false }
            return targetSequence[stepIdx] == index
        }()
        let illuminatedNumber: Int? = isCurrentlyIlluminated ? ((revealedStepIndex ?? 0) + 1) : nil
        let failedTargetStep: Int? = {
            if case .feedback(false) = phase, let idx = targetSequence.firstIndex(of: index) {
                return idx + 1
            }
            return nil
        }()

        let fillColor: Color = {
            if isWrong { return ShunroColor.vermilion }
            if isCurrentlyIlluminated { return ShunroColor.indigo }
            if recalledStep != nil { return ShunroColor.sage }
            if failedTargetStep != nil { return ShunroColor.indigo.opacity(0.45) }
            return ShunroColor.washi
        }()

        let badgeNumber: Int? = illuminatedNumber ?? recalledStep ?? failedTargetStep

        Button {
            handleTap(index)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(fillColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(
                                fillColor == ShunroColor.washi ? ShunroColor.hairline : Color.clear,
                                lineWidth: 1.2
                            )
                    )
                    .aspectRatio(1, contentMode: .fit)

                if let badgeNumber {
                    Text("\(badgeNumber)")
                        .font(.system(size: gridSize >= 5 ? 16 : 20, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.white)
                }
            }
        }
        .buttonStyle(ShunroPressButtonStyle())
        .disabled(!isRecallingActive || recalledStep != nil)
        .animation(.easeOut(duration: 0.14), value: fillColor)
    }

    private func startLevel(_ nextLevel: Int) {
        phaseTask?.cancel()
        level = nextLevel
        recalledOrder = [:]
        nextExpectedStep = 0
        wrongTile = nil
        revealedStepIndex = nil
        isPeekingHint = false

        let dimension: Int
        let sequenceCount: Int
        switch nextLevel {
        case 1: dimension = 3; sequenceCount = 3
        case 2: dimension = 3; sequenceCount = 4
        case 3: dimension = 4; sequenceCount = 4
        case 4: dimension = 4; sequenceCount = 5
        case 5: dimension = 4; sequenceCount = 6
        case 6: dimension = 4; sequenceCount = 7
        case 7: dimension = 5; sequenceCount = 7
        case 8: dimension = 5; sequenceCount = 8
        default: dimension = 5; sequenceCount = min(9 + (nextLevel - 9), 11)
        }

        gridSize = dimension
        let total = dimension * dimension
        var pool = Array(0..<total)
        var ordered: [Int] = []
        for _ in 0..<sequenceCount {
            let pick = Int(rng.next() % UInt64(pool.count))
            ordered.append(pool.remove(at: pick))
        }
        targetSequence = ordered
        recallDuration = max(4.0, 3.0 + Double(sequenceCount) * 1.15)
        recallTimeLeft = recallDuration
        phase = .showing

        // Play ordered sequence one tile at a time
        let stepOnMs = max(360, 580 - (nextLevel * 22))
        let stepGapMs = 130
        phaseTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(260))
            for idx in 0..<ordered.count {
                guard !Task.isCancelled else { return }
                revealedStepIndex = idx
                HapticsEngine.tap()
                ZenSoundEngine.shared.playStepTone(step: idx)
                try? await Task.sleep(for: .milliseconds(stepOnMs))
                guard !Task.isCancelled else { return }
                revealedStepIndex = nil
                try? await Task.sleep(for: .milliseconds(stepGapMs))
            }
            guard !Task.isCancelled else { return }
            if case .showing = phase {
                recallTimeLeft = recallDuration
                phase = .recalling
            }
        }
    }

    private func handleTap(_ index: Int) {
        guard isRecallingActive, nextExpectedStep < targetSequence.count else { return }

        if targetSequence[nextExpectedStep] == index {
            let stepNum = nextExpectedStep + 1
            recalledOrder[index] = stepNum
            nextExpectedStep += 1
            HapticsEngine.tap()
            ZenSoundEngine.shared.playStepTone(step: stepNum - 1)

            if nextExpectedStep == targetSequence.count {
                streak += 1
                maxLevelCleared = max(maxLevelCleared, level)
                let speedBonus = Int(recallFraction * 35.0)
                score += (level * 70) + (streak * 20) + speedBonus
                HapticsEngine.success()
                ZenSoundEngine.shared.playRitualChime()
                phase = .feedback(success: true)
                phaseTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(600))
                    guard !Task.isCancelled else { return }
                    if case .finished = phase { return }
                    startLevel(level + 1)
                }
            }
        } else {
            handleLevelFailure(wrongIndex: index)
        }
    }

    private func handleLevelFailure(wrongIndex: Int?) {
        wrongTile = wrongIndex
        streak = 0
        HapticsEngine.error()
        ZenSoundEngine.shared.playSoftError()
        phase = .feedback(success: false)
        phaseTask?.cancel()
        phaseTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(950))
            guard !Task.isCancelled else { return }
            if case .finished = phase { return }
            startLevel(max(1, level - 1))
        }
    }

    private func triggerRewardedHint() {
        isPausedForAd = true
        AdMobManager.shared.showRewarded(
            onEarned: {
                isPausedForAd = false
                replayRemainingSequenceHint()
            },
            onUnavailable: {
                isPausedForAd = false
                toastMessage = L10n.t(.adNotReadyFallback, lang)
                replayRemainingSequenceHint()
            }
        )
    }

    private func replayRemainingSequenceHint() {
        hintUsedThisRound = true
        isPeekingHint = true
        HapticsEngine.success()
        phaseTask?.cancel()
        phaseTask = Task { @MainActor in
            for idx in nextExpectedStep..<targetSequence.count {
                guard !Task.isCancelled else { return }
                revealedStepIndex = idx
                HapticsEngine.tap()
                ZenSoundEngine.shared.playStepTone(step: idx)
                try? await Task.sleep(for: .milliseconds(420))
                guard !Task.isCancelled else { return }
                revealedStepIndex = nil
                try? await Task.sleep(for: .milliseconds(110))
            }
            guard !Task.isCancelled else { return }
            recallTimeLeft = min(recallDuration, recallTimeLeft + 3.0)
            isPeekingHint = false
        }
    }

    private func finishGame() {
        phaseTask?.cancel()
        phase = .finished
        let reportedLevel = max(1, maxLevelCleared)
        let normalized = min(250, max(45, (reportedLevel * 30) + min(45, score / 28)))
        onFinish(GameOutcome(gameType: .memoryMatrix, rawMetric: reportedLevel, normalizedScore: normalized))
    }
}
