import QuartzCore
import SwiftUI

struct ReflexPulseView: View {
    let seed: UInt64
    let roundLabel: String?
    let onFinish: (GameOutcome) -> Void
    let onExit: () -> Void

    @Environment(LanguageManager.self) private var languageManager

    private enum TrialState {
        case waiting
        case go(startedAt: CFTimeInterval)
        case decoy
        case feedback(text: String, isPenalty: Bool)
        case summary
    }

    private let totalTrials = 5

    @State private var rng: SeededGenerator
    @State private var trialIndex: Int = 1
    @State private var trialTimesMs: [Int] = []
    @State private var state: TrialState = .waiting
    @State private var trialTask: Task<Void, Never>? = nil
    @State private var usedRetrySlowest: Bool = false
    @State private var isRedoingSlowest: Bool = false
    @State private var toastMessage: String? = nil

    init(seed: UInt64, roundLabel: String?, onFinish: @escaping (GameOutcome) -> Void, onExit: @escaping () -> Void) {
        self.seed = seed
        self.roundLabel = roundLabel
        self.onFinish = onFinish
        self.onExit = onExit
        _rng = State(initialValue: SeededGenerator(seed: seed))
    }

    private var lang: AppLanguage { languageManager.current }

    private var averageMs: Int {
        guard !trialTimesMs.isEmpty else { return 0 }
        return trialTimesMs.reduce(0, +) / trialTimesMs.count
    }

    var body: some View {
        VStack(spacing: 0) {
            GameTopHeader(
                roundIndex: roundLabel == nil ? nil : 4,
                subtitle: roundLabel ?? GameType.reflexPulse.title(lang),
                timeRemaining: nil,
                rightLabel: L10n.f(.reflexTrialFormat, lang, min(trialIndex, totalTrials)),
                onExit: onExit
            )

            // Trial dots + live average
            HStack {
                HStack(spacing: 6) {
                    ForEach(0..<totalTrials, id: \.self) { idx in
                        Circle()
                            .fill(idx < trialTimesMs.count ? ShunroColor.sage : ShunroColor.hairline)
                            .frame(width: 9, height: 9)
                    }
                }

                Spacer()

                if !trialTimesMs.isEmpty {
                    Text("\(L10n.t(.reflexAvgLabel, lang)): \(averageMs) ms")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(ShunroColor.sumi)
                }
            }
            .padding(.horizontal, ShunroSpacing.lg)
            .padding(.top, ShunroSpacing.sm)

            Spacer()

            if case .summary = state {
                summaryPanel
            } else {
                reactionPad
            }

            Spacer()

            if let toastMessage {
                Text(toastMessage)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(ShunroColor.muted)
                    .padding(.bottom, 8)
            }

            if case .summary = state {
                VStack(spacing: 10) {
                    ShunroPrimaryButton(
                        title: L10n.t(.roundComplete, lang),
                        trailingImage: "arrow.right"
                    ) {
                        completeGame()
                    }

                    if !usedRetrySlowest {
                        ShunroSecondaryButton(
                            title: L10n.t(.rewardedRetryTrialCTA, lang),
                            systemImage: "play.circle.fill"
                        ) {
                            triggerRedoSlowestAd()
                        }
                    }
                }
                .padding(.horizontal, ShunroSpacing.lg)
                .padding(.bottom, ShunroSpacing.lg)
            } else {
                Spacer().frame(height: 64)
            }
        }
        .background(ShunroColor.washi.ignoresSafeArea())
        .onAppear { beginTrial() }
        .onDisappear { trialTask?.cancel() }
    }

    private var reactionPad: some View {
        Button {
            handlePadTap()
        } label: {
            VStack(spacing: 16) {
                Image(systemName: padIcon)
                    .font(.system(size: 42, weight: .semibold))
                    .foregroundStyle(padForeground)

                Text(padHeadline)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(padForeground)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 310)
            .background(padBackground)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(padBorder, lineWidth: 1.5)
            )
            .padding(.horizontal, ShunroSpacing.lg)
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.12), value: padHeadline)
    }

    private var summaryPanel: some View {
        ShunroCard(padding: 24, cornerRadius: ShunroRadius.lg) {
            VStack(spacing: 16) {
                Text(L10n.t(.reflexAvgLabel, lang).uppercased())
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .tracking(1.0)
                    .foregroundStyle(ShunroColor.muted)

                Text("\(averageMs) ms")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(ShunroColor.sumi)

                HStack(spacing: 8) {
                    ForEach(Array(trialTimesMs.enumerated()), id: \.offset) { idx, ms in
                        VStack(spacing: 4) {
                            Text("#\(idx + 1)")
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(ShunroColor.subtleText)
                            Text("\(ms)")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(ShunroColor.sumi)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(ShunroColor.washi)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, ShunroSpacing.lg)
    }

    private var padBackground: Color {
        switch state {
        case .waiting: return ShunroColor.surface
        case .go: return ShunroColor.sage
        case .decoy: return ShunroColor.vermilion
        case .feedback(_, let penalty): return penalty ? ShunroColor.vermilionTint : ShunroColor.sageTint
        case .summary: return ShunroColor.surface
        }
    }

    private var padForeground: Color {
        switch state {
        case .waiting: return ShunroColor.sumi
        case .go, .decoy: return Color.white
        case .feedback(_, let penalty): return penalty ? ShunroColor.vermilion : ShunroColor.sage
        case .summary: return ShunroColor.sumi
        }
    }

    private var padBorder: Color {
        switch state {
        case .waiting: return ShunroColor.hairline
        default: return .clear
        }
    }

    private var padIcon: String {
        switch state {
        case .waiting: return "circle.dotted"
        case .go: return "bolt.fill"
        case .decoy: return "hand.raised.fill"
        case .feedback(_, let penalty): return penalty ? "exclamationmark.triangle.fill" : "checkmark.circle.fill"
        case .summary: return "flag.checkered"
        }
    }

    private var padHeadline: String {
        switch state {
        case .waiting: return L10n.t(.reflexWait, lang)
        case .go: return L10n.t(.reflexTapNow, lang)
        case .decoy: return L10n.t(.reflexDontTap, lang)
        case .feedback(let text, _): return text
        case .summary: return "\(averageMs) ms"
        }
    }

    private func beginTrial() {
        trialTask?.cancel()
        state = .waiting

        let delayMs = 1350 + Int(rng.next() % 1900)
        let shouldDecoy = trialIndex >= 2 && (rng.next() % 10) < 3

        trialTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(delayMs))
            guard !Task.isCancelled else { return }

            if shouldDecoy {
                state = .decoy
                HapticsEngine.tap()
                ZenSoundEngine.shared.playDecoyPulse()
                try? await Task.sleep(for: .milliseconds(950))
                guard !Task.isCancelled else { return }
                if case .decoy = state {
                    // User successfully resisted the decoy — trigger real GO shortly after!
                    state = .waiting
                    let followMs = 750 + Int(rng.next() % 950)
                    try? await Task.sleep(for: .milliseconds(followMs))
                    guard !Task.isCancelled else { return }
                    state = .go(startedAt: CACurrentMediaTime())
                    HapticsEngine.medium()
                    ZenSoundEngine.shared.playReflexGo()
                }
            } else {
                state = .go(startedAt: CACurrentMediaTime())
                HapticsEngine.medium()
                ZenSoundEngine.shared.playReflexGo()
            }
        }
    }

    private func handlePadTap() {
        switch state {
        case .waiting:
            trialTask?.cancel()
            HapticsEngine.error()
            ZenSoundEngine.shared.playSoftError()
            recordTrialResult(ms: 420, label: L10n.t(.reflexTooEarly, lang), isPenalty: true)

        case .decoy:
            trialTask?.cancel()
            HapticsEngine.error()
            ZenSoundEngine.shared.playSoftError()
            recordTrialResult(ms: 460, label: L10n.t(.reflexDecoyPenalty, lang), isPenalty: true)

        case .go(let startedAt):
            let elapsedMs = max(120, min(900, Int((CACurrentMediaTime() - startedAt) * 1000.0)))
            HapticsEngine.success()
            ZenSoundEngine.shared.playWoodTap()
            recordTrialResult(ms: elapsedMs, label: "\(elapsedMs) ms", isPenalty: false)

        case .feedback, .summary:
            break
        }
    }

    private func recordTrialResult(ms: Int, label: String, isPenalty: Bool) {
        if isRedoingSlowest {
            if let maxIndex = trialTimesMs.indices.max(by: { trialTimesMs[$0] < trialTimesMs[$1] }) {
                trialTimesMs[maxIndex] = min(trialTimesMs[maxIndex], ms)
            }
            isRedoingSlowest = false
            state = .feedback(text: label, isPenalty: isPenalty)
            trialTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(850))
                guard !Task.isCancelled else { return }
                state = .summary
            }
            return
        }

        trialTimesMs.append(ms)
        state = .feedback(text: label, isPenalty: isPenalty)

        trialTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(850))
            guard !Task.isCancelled else { return }
            if trialTimesMs.count >= totalTrials {
                state = .summary
            } else {
                trialIndex += 1
                beginTrial()
            }
        }
    }

    private func triggerRedoSlowestAd() {
        AdMobManager.shared.showRewarded(
            onEarned: {
                usedRetrySlowest = true
                isRedoingSlowest = true
                beginTrial()
            },
            onUnavailable: {
                usedRetrySlowest = true
                isRedoingSlowest = true
                toastMessage = L10n.t(.adNotReadyFallback, lang)
                beginTrial()
            }
        )
    }

    private func completeGame() {
        let avg = max(150, averageMs)
        // 170ms -> 250 pts, 250ms -> 200 pts, 420ms -> 85 pts
        let normalized = min(250, max(50, Int(360.0 - (Double(avg) * 0.65))))
        onFinish(GameOutcome(gameType: .reflexPulse, rawMetric: avg, normalizedScore: normalized))
    }
}
