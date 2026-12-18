import Foundation

struct MasteryRank: Identifiable {
    let tier: Int
    let roman: String
    let minXP: Int
    let titles: (en: String, ja: String, zhHant: String, zhHans: String)

    var id: Int { tier }

    func title(_ lang: AppLanguage) -> String {
        switch lang {
        case .en: return titles.en
        case .ja: return titles.ja
        case .zhHant: return titles.zhHant
        case .zhHans: return titles.zhHans
        }
    }

    static let all: [MasteryRank] = [
        MasteryRank(tier: 1, roman: "I", minXP: 0, titles: ("Initiate", "入門", "入門", "入门")),
        MasteryRank(tier: 2, roman: "II", minXP: 300, titles: ("Seeker", "探求", "探求", "探求")),
        MasteryRank(tier: 3, roman: "III", minXP: 800, titles: ("Focused", "集中", "專注", "专注")),
        MasteryRank(tier: 4, roman: "IV", minXP: 1_600, titles: ("Lucid", "明晰", "明晰", "明晰")),
        MasteryRank(tier: 5, roman: "V", minXP: 2_800, titles: ("Disciplined", "鍛錬", "鍛鍊", "锻炼")),
        MasteryRank(tier: 6, roman: "VI", minXP: 4_500, titles: ("Sharp", "鋭敏", "銳敏", "锐敏")),
        MasteryRank(tier: 7, roman: "VII", minXP: 6_800, titles: ("Flow", "流水", "流水", "流水")),
        MasteryRank(tier: 8, roman: "VIII", minXP: 9_800, titles: ("Adept", "達人", "達人", "达人")),
        MasteryRank(tier: 9, roman: "IX", minXP: 13_500, titles: ("Sage", "賢者", "賢者", "贤者")),
        MasteryRank(tier: 10, roman: "X", minXP: 18_000, titles: ("Grandmaster", "師範", "宗師", "宗师"))
    ]

    static func current(for xp: Int) -> MasteryRank {
        var matched = all[0]
        for rank in all where xp >= rank.minXP {
            matched = rank
        }
        return matched
    }

    static func next(after rank: MasteryRank) -> MasteryRank? {
        all.first { $0.tier == rank.tier + 1 }
    }

    static func progress(for xp: Int) -> Double {
        let cur = current(for: xp)
        guard let nxt = next(after: cur) else { return 1.0 }
        let span = max(1, nxt.minXP - cur.minXP)
        return min(max(Double(xp - cur.minXP) / Double(span), 0), 1)
    }
}

enum CognitiveArchetype {
    case balanced
    case ironMemory
    case flashCalculator
    case unshakeableFocus
    case lightningReflex

    static func evaluate(record: DailyRecord) -> CognitiveArchetype {
        let scores: [(CognitiveArchetype, Int)] = [
            (.ironMemory, record.memoryNormalized),
            (.flashCalculator, record.mathNormalized),
            (.unshakeableFocus, record.stroopNormalized),
            (.lightningReflex, record.reflexNormalized)
        ]
        let maxScore = scores.map(\.1).max() ?? 0
        let minScore = scores.map(\.1).min() ?? 0
        if maxScore - minScore <= 18 {
            return .balanced
        }
        return scores.max(by: { $0.1 < $1.1 })?.0 ?? .balanced
    }

    var systemImage: String {
        switch self {
        case .balanced: return "circle.hexagongrid"
        case .ironMemory: return "square.grid.2x2"
        case .flashCalculator: return "plus.forwardslash.minus"
        case .unshakeableFocus: return "eye"
        case .lightningReflex: return "bolt.fill"
        }
    }

    func title(_ lang: AppLanguage) -> String {
        switch self {
        case .balanced: return L10n.t(.archetypeBalanced, lang)
        case .ironMemory: return L10n.t(.archetypeMemory, lang)
        case .flashCalculator: return L10n.t(.archetypeMath, lang)
        case .unshakeableFocus: return L10n.t(.archetypeFocus, lang)
        case .lightningReflex: return L10n.t(.archetypeReflex, lang)
        }
    }
}
