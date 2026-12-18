import Foundation
import SwiftData
import UserNotifications

@MainActor
@Observable
final class ShunroStore {
    private let context: ModelContext

    private(set) var records: [DailyRecord] = []
    private(set) var practiceBests: [GameType: PracticeBest] = [:]

    // Practice quota (free daily runs + 24h Rewarded Video unlimited unlock)
    private static let freeRunsPerDay = 3
    private static let practiceDateKeyStorage = "shunro_practice_quota_date"
    private static let practiceUsedCountStorage = "shunro_practice_quota_used"
    private static let unlimitedUntilStorage = "shunro_unlimited_until"
    private static let totalXPStorage = "shunro_total_xp"

    var freeRunsUsedToday: Int = 0
    var unlimitedUntil: Date? = nil
    private(set) var totalXP: Int = 0

    init(context: ModelContext) {
        self.context = context
        loadQuotaState()
        refresh()
    }

    func refresh() {
        let recordDesc = FetchDescriptor<DailyRecord>(
            sortBy: [SortDescriptor(\.dateKey, order: .reverse)]
        )
        records = (try? context.fetch(recordDesc)) ?? []

        let bestDesc = FetchDescriptor<PracticeBest>()
        let fetchedBests = (try? context.fetch(bestDesc)) ?? []
        var map: [GameType: PracticeBest] = [:]
        for item in fetchedBests {
            if let type = GameType(rawValue: item.gameTypeRaw) {
                map[type] = item
            }
        }
        practiceBests = map
        let storedXP = UserDefaults.standard.integer(forKey: Self.totalXPStorage)
        let derivedFloor = records.reduce(0) { $0 + 120 + ($1.brainIndex / 5) }
        totalXP = max(storedXP, derivedFloor)
        loadQuotaState()
    }

    var currentRank: MasteryRank {
        MasteryRank.current(for: totalXP)
    }

    var nextRank: MasteryRank? {
        MasteryRank.next(after: currentRank)
    }

    var rankProgress: Double {
        MasteryRank.progress(for: totalXP)
    }

    private func awardXP(_ delta: Int) {
        totalXP += max(0, delta)
        UserDefaults.standard.set(totalXP, forKey: Self.totalXPStorage)
    }

    // MARK: - Daily Records

    var todayKey: String { ShunroDateKey.string(for: Date()) }

    var todayRecord: DailyRecord? {
        records.first { $0.dateKey == todayKey }
    }

    var latestRecord: DailyRecord? {
        records.first
    }

    var previousRecordBeforeLatest: DailyRecord? {
        guard records.count >= 2 else { return nil }
        return records[1]
    }

    var displayedBrainIndex: Int {
        latestRecord?.brainIndex ?? 0
    }

    var brainIndexDelta: Int? {
        guard let latest = latestRecord, let previous = previousRecordBeforeLatest else { return nil }
        return latest.brainIndex - previous.brainIndex
    }

    var hasCompletedToday: Bool {
        todayRecord != nil
    }

    var completedDaysCount: Int {
        records.count
    }

    var currentStreak: Int {
        let completedSet = Set(records.map(\.dateKey))
        guard !completedSet.isEmpty else { return 0 }

        var streak = 0
        var offset = completedSet.contains(todayKey) ? 0 : 1

        while true {
            let key = ShunroDateKey.string(for: ShunroDateKey.date(daysAgo: offset))
            if completedSet.contains(key) {
                streak += 1
                offset += 1
            } else {
                break
            }
        }
        return streak
    }

    var bestStreak: Int {
        let keys = Set(records.map(\.dateKey)).sorted()
        guard !keys.isEmpty else { return 0 }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dates = keys.compactMap { formatter.date(from: $0) }
        guard !dates.isEmpty else { return 0 }

        var best = 1
        var running = 1
        let cal = Calendar.current
        for i in 1..<dates.count {
            let diff = cal.dateComponents([.day], from: dates[i - 1], to: dates[i]).day ?? 0
            if diff == 1 {
                running += 1
                best = max(best, running)
            } else if diff > 1 {
                running = 1
            }
        }
        return best
    }

    func saveDailyWorkout(outcomes: [GameOutcome]) -> DailyRecord {
        let map = Dictionary(uniqueKeysWithValues: outcomes.map { ($0.gameType, $0) })

        let mem = map[.memoryMatrix] ?? GameOutcome(gameType: .memoryMatrix, rawMetric: 3, normalizedScore: 100)
        let math = map[.speedMath] ?? GameOutcome(gameType: .speedMath, rawMetric: 100, normalizedScore: 100)
        let stroop = map[.colorTrap] ?? GameOutcome(gameType: .colorTrap, rawMetric: 50, normalizedScore: 100)
        let reflex = map[.reflexPulse] ?? GameOutcome(gameType: .reflexPulse, rawMetric: 320, normalizedScore: 100)

        let totalIndex = min(max(mem.normalizedScore + math.normalizedScore + stroop.normalizedScore + reflex.normalizedScore, 0), 1000)
        let key = todayKey

        let saved: DailyRecord
        if let existing = todayRecord {
            existing.attemptsCount += 1
            existing.completedAt = Date()
            if totalIndex >= existing.brainIndex {
                existing.brainIndex = totalIndex
                existing.memoryLevel = mem.rawMetric
                existing.memoryNormalized = mem.normalizedScore
                existing.mathScore = math.rawMetric
                existing.mathNormalized = math.normalizedScore
                existing.stroopAccuracy = stroop.rawMetric
                existing.stroopNormalized = stroop.normalizedScore
                existing.reflexAvgMs = reflex.rawMetric
                existing.reflexNormalized = reflex.normalizedScore
            }
            saved = existing
        } else {
            let newRecord = DailyRecord(
                dateKey: key,
                completedAt: Date(),
                brainIndex: totalIndex,
                memoryLevel: mem.rawMetric,
                memoryNormalized: mem.normalizedScore,
                mathScore: math.rawMetric,
                mathNormalized: math.normalizedScore,
                stroopAccuracy: stroop.rawMetric,
                stroopNormalized: stroop.normalizedScore,
                reflexAvgMs: reflex.rawMetric,
                reflexNormalized: reflex.normalizedScore,
                attemptsCount: 1
            )
            context.insert(newRecord)
            saved = newRecord
        }

        for outcome in outcomes {
            recordPracticeBest(for: outcome.gameType, rawValue: outcome.rawMetric, countRun: false)
        }

        awardXP(120 + (totalIndex / 5))
        try? context.save()
        refresh()
        return saved
    }

    func recordPracticeOutcome(_ outcome: GameOutcome) {
        recordPracticeBest(for: outcome.gameType, rawValue: outcome.rawMetric, countRun: true)
        awardXP(45)
        try? context.save()
        refresh()
    }

    private func recordPracticeBest(for type: GameType, rawValue: Int, countRun: Bool) {
        if let existing = practiceBests[type] {
            if countRun { existing.totalRuns += 1 }
            let isBetter = type.isLowerBetter ? (rawValue > 0 && rawValue < existing.bestValue) : (rawValue > existing.bestValue)
            if isBetter {
                existing.bestValue = rawValue
            }
            existing.updatedAt = Date()
        } else {
            let best = PracticeBest(gameType: type, bestValue: rawValue, totalRuns: countRun ? 1 : 0)
            context.insert(best)
        }
    }

    func personalBestString(for type: GameType, lang: AppLanguage) -> String {
        if let best = practiceBests[type] {
            return type.formatMetric(best.bestValue, lang: lang)
        }
        return L10n.t(.notPlayedYet, lang)
    }

    // MARK: - Analytics (7-Day Chart, Pillars, 28-Day Heatmap)

    func last7DaysSeries(lang: AppLanguage) -> [DayIndexPoint] {
        let byKey = Dictionary(uniqueKeysWithValues: records.map { ($0.dateKey, $0) })
        return (0..<7).reversed().map { daysAgo in
            let date = ShunroDateKey.date(daysAgo: daysAgo)
            let key = ShunroDateKey.string(for: date)
            return DayIndexPoint(
                id: key,
                date: date,
                label: ShunroDateKey.weekdayInitial(for: date, lang: lang),
                score: byKey[key]?.brainIndex
            )
        }
    }

    var sevenDayAverage: Int {
        let recent = (0..<7).compactMap { daysAgo -> Int? in
            let key = ShunroDateKey.string(for: ShunroDateKey.date(daysAgo: daysAgo))
            return records.first(where: { $0.dateKey == key })?.brainIndex
        }
        guard !recent.isEmpty else { return 0 }
        return recent.reduce(0, +) / recent.count
    }

    var weekOverWeekPercent: Double? {
        let byKey = Dictionary(uniqueKeysWithValues: records.map { ($0.dateKey, $0.brainIndex) })
        let thisWeek = (0..<7).compactMap { byKey[ShunroDateKey.string(for: ShunroDateKey.date(daysAgo: $0))] }
        let prevWeek = (7..<14).compactMap { byKey[ShunroDateKey.string(for: ShunroDateKey.date(daysAgo: $0))] }
        guard !thisWeek.isEmpty, !prevWeek.isEmpty else { return nil }
        let avgNow = Double(thisWeek.reduce(0, +)) / Double(thisWeek.count)
        let avgPrev = Double(prevWeek.reduce(0, +)) / Double(prevWeek.count)
        guard avgPrev > 0 else { return nil }
        return ((avgNow - avgPrev) / avgPrev) * 100.0
    }

    func pillarPercent(for type: GameType) -> Int {
        let slice = Array(records.prefix(14))
        guard !slice.isEmpty else { return 0 }
        let values: [Int] = slice.map { rec in
            switch type {
            case .memoryMatrix: return rec.memoryNormalized
            case .speedMath: return rec.mathNormalized
            case .colorTrap: return rec.stroopNormalized
            case .reflexPulse: return rec.reflexNormalized
            }
        }
        let avg250 = Double(values.reduce(0, +)) / Double(values.count)
        return min(max(Int((avg250 / 250.0) * 100.0), 0), 100)
    }

    var heatmap28Days: [HeatmapCell] {
        let byKey = Dictionary(uniqueKeysWithValues: records.map { ($0.dateKey, $0.brainIndex) })
        return (0..<28).reversed().map { daysAgo in
            let date = ShunroDateKey.date(daysAgo: daysAgo)
            let key = ShunroDateKey.string(for: date)
            let score = byKey[key]
            let intensity: Int
            if let score {
                if score >= 780 { intensity = 3 }
                else if score >= 600 { intensity = 2 }
                else { intensity = 1 }
            } else {
                intensity = 0
            }
            return HeatmapCell(id: key, date: date, intensity: intensity, isToday: daysAgo == 0)
        }
    }

    // MARK: - Practice Quota & Rewarded Unlimited Unlock

    private func loadQuotaState() {
        let savedDate = UserDefaults.standard.string(forKey: Self.practiceDateKeyStorage)
        if savedDate == todayKey {
            freeRunsUsedToday = UserDefaults.standard.integer(forKey: Self.practiceUsedCountStorage)
        } else {
            freeRunsUsedToday = 0
            UserDefaults.standard.set(todayKey, forKey: Self.practiceDateKeyStorage)
            UserDefaults.standard.set(0, forKey: Self.practiceUsedCountStorage)
        }

        let ts = UserDefaults.standard.double(forKey: Self.unlimitedUntilStorage)
        if ts > Date().timeIntervalSince1970 {
            unlimitedUntil = Date(timeIntervalSince1970: ts)
        } else {
            unlimitedUntil = nil
        }
    }

    var isUnlimitedPracticeActive: Bool {
        guard let until = unlimitedUntil else { return false }
        return until > Date()
    }

    var unlimitedHoursRemaining: Int {
        guard let until = unlimitedUntil else { return 0 }
        let seconds = max(0, until.timeIntervalSinceNow)
        return max(1, Int(ceil(seconds / 3600.0)))
    }

    var freePracticeRunsRemaining: Int {
        max(0, Self.freeRunsPerDay - freeRunsUsedToday)
    }

    var canStartPracticeWithoutAd: Bool {
        isUnlimitedPracticeActive || freePracticeRunsRemaining > 0
    }

    func consumePracticeRunIfNeeded() {
        guard !isUnlimitedPracticeActive else { return }
        freeRunsUsedToday += 1
        UserDefaults.standard.set(todayKey, forKey: Self.practiceDateKeyStorage)
        UserDefaults.standard.set(freeRunsUsedToday, forKey: Self.practiceUsedCountStorage)
    }

    func grantUnlimitedPractice24Hours() {
        let expiry = Date().addingTimeInterval(24 * 3600)
        unlimitedUntil = expiry
        UserDefaults.standard.set(expiry.timeIntervalSince1970, forKey: Self.unlimitedUntilStorage)
    }

    // MARK: - Local Daily Reminder Notifications ($0 backend)

    func configureDailyReminder(enabled: Bool, hour: Int, minute: Int, lang: AppLanguage) async -> Bool {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["shunro.daily.ritual"])

        guard enabled else { return true }

        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted else { return false }

        let content = UNMutableNotificationContent()
        content.title = L10n.t(.reminderNotifTitle, lang)
        content.body = L10n.t(.reminderNotifBody, lang)
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: "shunro.daily.ritual", content: content, trigger: trigger)
        try? await center.add(request)
        return true
    }
}
