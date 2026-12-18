import Foundation
import SwiftData
import SwiftUI

enum GameType: String, CaseIterable, Identifiable, Codable {
    case memoryMatrix
    case speedMath
    case colorTrap
    case reflexPulse

    var id: String { rawValue }

    var roundIndex: Int {
        switch self {
        case .memoryMatrix: return 1
        case .speedMath: return 2
        case .colorTrap: return 3
        case .reflexPulse: return 4
        }
    }

    var systemImage: String {
        switch self {
        case .memoryMatrix: return "square.grid.2x2"
        case .speedMath: return "plus.forwardslash.minus"
        case .colorTrap: return "paintpalette"
        case .reflexPulse: return "bolt.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .memoryMatrix: return ShunroColor.indigo
        case .speedMath: return ShunroColor.vermilion
        case .colorTrap: return ShunroColor.sage
        case .reflexPulse: return ShunroColor.ochre
        }
    }

    var tintBackground: Color {
        switch self {
        case .memoryMatrix: return ShunroColor.indigoTint
        case .speedMath: return ShunroColor.vermilionTint
        case .colorTrap: return ShunroColor.sageTint
        case .reflexPulse: return ShunroColor.ochreTint
        }
    }

    func title(_ lang: AppLanguage) -> String {
        switch self {
        case .memoryMatrix: return L10n.t(.gameMemoryTitle, lang)
        case .speedMath: return L10n.t(.gameMathTitle, lang)
        case .colorTrap: return L10n.t(.gameStroopTitle, lang)
        case .reflexPulse: return L10n.t(.gameReflexTitle, lang)
        }
    }

    func description(_ lang: AppLanguage) -> String {
        switch self {
        case .memoryMatrix: return L10n.t(.gameMemoryDesc, lang)
        case .speedMath: return L10n.t(.gameMathDesc, lang)
        case .colorTrap: return L10n.t(.gameStroopDesc, lang)
        case .reflexPulse: return L10n.t(.gameReflexDesc, lang)
        }
    }

    func formatMetric(_ rawValue: Int, lang: AppLanguage) -> String {
        switch self {
        case .memoryMatrix: return L10n.f(.levelPrefix, lang, rawValue)
        case .speedMath: return L10n.f(.ptsSuffix, lang, rawValue)
        case .colorTrap: return L10n.f(.accSuffix, lang, rawValue)
        case .reflexPulse: return L10n.f(.msSuffix, lang, rawValue)
        }
    }

    var isLowerBetter: Bool {
        self == .reflexPulse
    }

    var seedSalt: UInt64 {
        switch self {
        case .memoryMatrix: return 0xA1B2C3D4E5F60001
        case .speedMath: return 0xA1B2C3D4E5F60002
        case .colorTrap: return 0xA1B2C3D4E5F60003
        case .reflexPulse: return 0xA1B2C3D4E5F60004
        }
    }
}

struct GameOutcome: Identifiable, Hashable {
    let id = UUID()
    let gameType: GameType
    /// Raw human-readable metric: Level (Memory), Points (Math), Accuracy % (Color Trap), Avg ms (Reflex)
    let rawMetric: Int
    /// Normalized contribution to the 0..1000 Daily Brain Index (0..250 per game)
    let normalizedScore: Int

    func formattedMetric(_ lang: AppLanguage) -> String {
        gameType.formatMetric(rawMetric, lang: lang)
    }
}

/// Deterministic SplitMix64 RNG so every player worldwide gets the exact same daily challenge offline.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    static func dailySeed(for date: Date = Date(), game: GameType) -> UInt64 {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        let y = UInt64(comps.year ?? 2026)
        let m = UInt64(comps.month ?? 1)
        let d = UInt64(comps.day ?? 1)
        let dayCode = y * 10_000 + m * 100 + d
        return dayCode &* 0x517CC1B727220A95 ^ game.seedSalt
    }
}

enum ShunroDateKey {
    static func string(for date: Date = Date()) -> String {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    static func date(daysAgo: Int, from reference: Date = Date()) -> Date {
        let start = Calendar.current.startOfDay(for: reference)
        return Calendar.current.date(byAdding: .day, value: -daysAgo, to: start) ?? start
    }

    static func shortLabel(for date: Date, lang: AppLanguage) -> String {
        let formatter = DateFormatter()
        formatter.locale = lang.locale
        formatter.setLocalizedDateFormatFromTemplate("MMMd")
        return formatter.string(from: date)
    }

    static func weekdayInitial(for date: Date, lang: AppLanguage) -> String {
        let formatter = DateFormatter()
        formatter.locale = lang.locale
        formatter.dateFormat = lang == .en ? "EEEEE" : "E"
        let raw = formatter.string(from: date)
        return String(raw.prefix(1))
    }
}

@Model
final class DailyRecord {
    @Attribute(.unique) var dateKey: String
    var completedAt: Date
    var brainIndex: Int
    var memoryLevel: Int
    var memoryNormalized: Int
    var mathScore: Int
    var mathNormalized: Int
    var stroopAccuracy: Int
    var stroopNormalized: Int
    var reflexAvgMs: Int
    var reflexNormalized: Int
    var attemptsCount: Int

    init(
        dateKey: String,
        completedAt: Date = Date(),
        brainIndex: Int,
        memoryLevel: Int,
        memoryNormalized: Int,
        mathScore: Int,
        mathNormalized: Int,
        stroopAccuracy: Int,
        stroopNormalized: Int,
        reflexAvgMs: Int,
        reflexNormalized: Int,
        attemptsCount: Int = 1
    ) {
        self.dateKey = dateKey
        self.completedAt = completedAt
        self.brainIndex = brainIndex
        self.memoryLevel = memoryLevel
        self.memoryNormalized = memoryNormalized
        self.mathScore = mathScore
        self.mathNormalized = mathNormalized
        self.stroopAccuracy = stroopAccuracy
        self.stroopNormalized = stroopNormalized
        self.reflexAvgMs = reflexAvgMs
        self.reflexNormalized = reflexNormalized
        self.attemptsCount = attemptsCount
    }
}

@Model
final class PracticeBest {
    @Attribute(.unique) var gameTypeRaw: String
    var bestValue: Int
    var totalRuns: Int
    var updatedAt: Date

    init(gameType: GameType, bestValue: Int, totalRuns: Int = 1, updatedAt: Date = Date()) {
        self.gameTypeRaw = gameType.rawValue
        self.bestValue = bestValue
        self.totalRuns = totalRuns
        self.updatedAt = updatedAt
    }
}

struct DayIndexPoint: Identifiable {
    let id: String
    let date: Date
    let label: String
    let score: Int?
}

struct HeatmapCell: Identifiable {
    let id: String
    let date: Date
    let intensity: Int // 0 = missed, 1 = <600, 2 = 600..779, 3 = 780+
    let isToday: Bool
}
