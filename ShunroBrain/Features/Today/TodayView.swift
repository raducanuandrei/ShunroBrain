import SwiftUI

struct TodayView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(ShunroStore.self) private var store

    let onStartDaily: () -> Void
    let onReviewTodayResult: (DailyRecord) -> Void
    let onStartPractice: (GameType) -> Void
    let onOpenSettings: () -> Void

    private var lang: AppLanguage { languageManager.current }

    private var deltaText: String? {
        guard let delta = store.brainIndexDelta else {
            return store.hasCompletedToday ? nil : L10n.t(.readyForFirst, lang)
        }
        let signed = delta >= 0 ? "+\(delta)" : "\(delta)"
        return L10n.f(.vsYesterday, lang, signed)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: ShunroSpacing.lg) {
                topBar
                masteryRankStrip
                heroCard
                modulesSection
            }
            .padding(.horizontal, ShunroSpacing.lg)
            .padding(.top, ShunroSpacing.sm)
            .padding(.bottom, ShunroSpacing.lg)
        }
        .background(ShunroColor.washi)
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            ShunroLogoMark(size: 26)
            Text("SHUNRO")
                .font(.system(size: 21, weight: .bold, design: .rounded))
                .tracking(0.6)
                .foregroundStyle(ShunroColor.sumi)

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(ShunroColor.vermilion)
                Text(L10n.f(.daysStreakSuffix, lang, store.currentStreak))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(ShunroColor.sumi)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(ShunroColor.surface)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(ShunroColor.hairline, lineWidth: 1))

            Button {
                HapticsEngine.tap()
                onOpenSettings()
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(ShunroColor.sumi)
                    .frame(width: 40, height: 40)
            }
            .accessibilityLabel(L10n.t(.settingsTitle, lang))
        }
    }

    private var masteryRankStrip: some View {
        let rank = store.currentRank
        let next = store.nextRank
        return ShunroCard(padding: 14, cornerRadius: ShunroRadius.md) {
            VStack(spacing: 8) {
                HStack {
                    HStack(spacing: 8) {
                        Text(rank.roman)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(ShunroColor.vermilion)
                            .frame(width: 24, height: 24)
                            .background(ShunroColor.vermilionTint)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                        Text(L10n.f(.rankLabelFormat, lang, rank.roman, rank.title(lang)))
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(ShunroColor.sumi)
                    }

                    Spacer()

                    if let next {
                        Text(L10n.f(.xpProgressFormat, lang, store.totalXP, next.minXP))
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(ShunroColor.muted)
                    } else {
                        Text(L10n.t(.maxRankBadge, lang))
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(ShunroColor.sage)
                    }
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(ShunroColor.surfaceSubtle)
                            .frame(height: 5)
                        Capsule()
                            .fill(ShunroColor.vermilion)
                            .frame(width: max(6, geo.size.width * store.rankProgress), height: 5)
                    }
                }
                .frame(height: 5)
            }
        }
    }

    private var heroCard: some View {
        ShunroCard(padding: 22, cornerRadius: ShunroRadius.lg) {
            VStack(spacing: 18) {
                HStack {
                    Text(L10n.t(.dailyRitual, lang))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(1.0)
                        .foregroundStyle(ShunroColor.muted)

                    Spacer()

                    HStack(spacing: 6) {
                        ForEach(0..<4, id: \.self) { idx in
                            Circle()
                                .fill(store.hasCompletedToday ? ShunroColor.sage : (idx == 0 ? ShunroColor.vermilion : ShunroColor.hairline))
                                .frame(width: 8, height: 8)
                        }
                    }
                }

                Text(store.hasCompletedToday ? L10n.t(.dailyCompleteTitle, lang) : L10n.t(.todaysWorkoutTitle, lang))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(ShunroColor.sumi)
                    .multilineTextAlignment(.center)

                BrainIndexRing(
                    score: store.displayedBrainIndex,
                    delta: store.brainIndexDelta ?? (store.hasCompletedToday ? 0 : nil),
                    indexLabel: L10n.t(.brainIndex, lang),
                    deltaText: deltaText
                )
                .padding(.vertical, 4)

                if let today = store.todayRecord {
                    ShunroPrimaryButton(
                        title: L10n.t(.playAgainDaily, lang),
                        trailingImage: "arrow.right"
                    ) {
                        onReviewTodayResult(today)
                    }
                } else {
                    ShunroPrimaryButton(
                        title: L10n.t(.startDailyWorkout, lang),
                        trailingImage: "arrow.right"
                    ) {
                        onStartDaily()
                    }
                }
            }
        }
    }

    private var modulesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(L10n.t(.cognitiveTraining, lang))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(ShunroColor.sumi)

                Spacer()

                Text(L10n.t(.fourModules, lang))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(ShunroColor.muted)
            }

            let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(GameType.allCases) { game in
                    moduleCard(game)
                }
            }
        }
    }

    private func moduleCard(_ game: GameType) -> some View {
        Button {
            HapticsEngine.tap()
            onStartPractice(game)
        } label: {
            ShunroCard(padding: 16, cornerRadius: ShunroRadius.md) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Image(systemName: game.systemImage)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(game.accentColor)

                        Spacer()

                        Text(L10n.t(.practiceBadge, lang))
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(ShunroColor.muted)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(ShunroColor.washi)
                            .clipShape(Capsule())
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(game.title(lang))
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(ShunroColor.sumi)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        Text(store.personalBestString(for: game, lang: lang))
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(ShunroColor.muted)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(ShunroPressButtonStyle())
    }
}
