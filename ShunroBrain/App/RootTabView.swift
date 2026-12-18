import SwiftUI

enum ShunroTab: Int, CaseIterable {
    case today
    case stats
    case practice

    var icon: String {
        switch self {
        case .today: return "calendar"
        case .stats: return "chart.bar.fill"
        case .practice: return "puzzlepiece.extension"
        }
    }

    func title(_ lang: AppLanguage) -> String {
        switch self {
        case .today: return L10n.t(.tabToday, lang)
        case .stats: return L10n.t(.tabStats, lang)
        case .practice: return L10n.t(.tabPractice, lang)
        }
    }
}

struct RootTabView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(ShunroStore.self) private var store

    @AppStorage("shunro_has_seen_welcome") private var hasSeenWelcome: Bool = false
    @State private var selectedTab: ShunroTab = .today
    @State private var showDailyWorkout: Bool = false
    @State private var activePracticeGame: GameType? = nil
    @State private var reviewingRecord: DailyRecord? = nil
    @State private var showSettings: Bool = false

    private var lang: AppLanguage { languageManager.current }

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch selectedTab {
                case .today:
                    TodayView(
                        onStartDaily: { showDailyWorkout = true },
                        onReviewTodayResult: { rec in reviewingRecord = rec },
                        onStartPractice: { game in launchPracticeFromToday(game) },
                        onOpenSettings: { showSettings = true }
                    )
                case .stats:
                    StatsView(onOpenSettings: { showSettings = true })
                case .practice:
                    PracticeView(onSelectGame: { game in activePracticeGame = game })
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            customTabBar
            AdaptiveBannerContainer()
        }
        .background(ShunroColor.washi.ignoresSafeArea())
        .fullScreenCover(isPresented: $showDailyWorkout) {
            DailyWorkoutFlowView(onDismiss: { showDailyWorkout = false })
        }
        .fullScreenCover(item: $activePracticeGame) { game in
            PracticeSessionView(gameType: game, onDismiss: { activePracticeGame = nil })
        }
        .fullScreenCover(item: $reviewingRecord) { record in
            DailyResultsView(
                record: record,
                streakCount: store.currentStreak,
                deltaVsYesterday: store.brainIndexDelta,
                onRetryDaily: {
                    reviewingRecord = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        showDailyWorkout = true
                    }
                },
                onDone: { reviewingRecord = nil }
            )
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .fullScreenCover(isPresented: Binding(get: { !hasSeenWelcome }, set: { if !$0 { hasSeenWelcome = true } })) {
            WelcomeRitualView(onBegin: {
                hasSeenWelcome = true
            })
        }
    }

    private var customTabBar: some View {
        HStack(spacing: 8) {
            ForEach(ShunroTab.allCases, id: \.self) { tab in
                let isSelected = selectedTab == tab
                Button {
                    HapticsEngine.tap()
                    selectedTab = tab
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 18, weight: isSelected ? .semibold : .medium))
                        Text(tab.title(lang))
                            .font(.system(size: 11, weight: isSelected ? .bold : .medium, design: .rounded))
                    }
                    .foregroundStyle(isSelected ? ShunroColor.vermilion : ShunroColor.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(isSelected ? ShunroColor.vermilionTint : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(ShunroColor.washi)
    }

    private func launchPracticeFromToday(_ game: GameType) {
        if store.canStartPracticeWithoutAd {
            store.consumePracticeRunIfNeeded()
            activePracticeGame = game
        } else {
            AdMobManager.shared.showRewarded(
                onEarned: {
                    store.grantUnlimitedPractice24Hours()
                    activePracticeGame = game
                },
                onUnavailable: {
                    activePracticeGame = game
                }
            )
        }
    }
}
