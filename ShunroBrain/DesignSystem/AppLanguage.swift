import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable, Codable {
    case en = "en"
    case ja = "ja"
    case zhHant = "zh-Hant"
    case zhHans = "zh-Hans"

    var id: String { rawValue }

    var nativeName: String {
        switch self {
        case .en: return "English"
        case .ja: return "日本語"
        case .zhHant: return "繁體中文"
        case .zhHans: return "简体中文"
        }
    }

    var shortBadge: String {
        switch self {
        case .en: return "EN"
        case .ja: return "日本語"
        case .zhHant: return "繁中"
        case .zhHans: return "简中"
        }
    }

    var locale: Locale {
        Locale(identifier: rawValue)
    }

    static func detectSystemDefault() -> AppLanguage {
        let preferred = Locale.preferredLanguages.first ?? "en"
        if preferred.hasPrefix("ja") {
            return .ja
        }
        if preferred.hasPrefix("zh-Hant") || preferred.hasPrefix("zh-TW") || preferred.hasPrefix("zh-HK") || preferred.hasPrefix("zh-MO") {
            return .zhHant
        }
        if preferred.hasPrefix("zh") {
            return .zhHans
        }
        return .en
    }
}

@MainActor
@Observable
final class LanguageManager {
    private static let storageKey = "shunro_app_language"

    var current: AppLanguage {
        didSet {
            UserDefaults.standard.set(current.rawValue, forKey: Self.storageKey)
        }
    }

    init() {
        if let saved = UserDefaults.standard.string(forKey: Self.storageKey),
           let parsed = AppLanguage(rawValue: saved) {
            self.current = parsed
        } else {
            self.current = AppLanguage.detectSystemDefault()
        }
    }

    func cycleLanguage() {
        let all = AppLanguage.allCases
        guard let idx = all.firstIndex(of: current) else { return }
        current = all[(idx + 1) % all.count]
    }
}

enum L10nKey {
    // Tabs & Chrome
    case tabToday, tabStats, tabPractice
    case settingsTitle, done, close, backToToday
    case sponsoredAd

    // Today Screen
    case dailyRitual
    case todaysWorkoutTitle
    case dailyCompleteTitle
    case brainIndex
    case vsYesterday
    case readyForFirst
    case startDailyWorkout
    case playAgainDaily
    case cognitiveTraining
    case fourModules
    case practiceBadge
    case daysStreakSuffix
    case freeNoSubscription

    // Game Names & Taglines
    case gameMemoryTitle, gameMemoryDesc
    case gameMathTitle, gameMathDesc
    case gameStroopTitle, gameStroopDesc
    case gameReflexTitle, gameReflexDesc

    // Game Metrics
    case levelPrefix, ptsSuffix, accSuffix, msSuffix, bestPrefix, notPlayedYet

    // Active Gameplay Common
    case roundOfFormat
    case scoreLabel
    case streakFormat
    case comboFormat
    case readyGo
    case timesUp
    case roundComplete
    case nextRound

    // Memory Matrix
    case memoryWatchPattern
    case memoryRecallTilesFormat
    case memoryCorrect
    case memoryWrong
    case rewardedHintCTA

    // Speed Math
    case mathPromptHint
    case rewardedTimeCTA

    // Color Trap (Stroop)
    case stroopInstruction
    case colorRed, colorBlue, colorGreen, colorOchre
    case rewardedSecondChanceCTA

    // Reflex Pulse
    case reflexWait
    case reflexTapNow
    case reflexDontTap
    case reflexTooEarly
    case reflexDecoyPenalty
    case reflexTrialFormat
    case reflexAvgLabel
    case rewardedRetryTrialCTA

    // Results & Share Card
    case dailyRitualComplete
    case dayStampFormat
    case shareDailyCard
    case rewardedRetryDailyCTA
    case shareCardFooter
    case shareMessageFormat

    // Stats Screen
    case statsTitle
    case sevenDayIndex
    case avgSuffix
    case thisWeekDeltaFormat
    case cognitiveBalance
    case scoreScaleLabel
    case ritualStreak
    case bestStreakFormat
    case twentyEightDays
    case lessLabel, moreLabel
    case pillarMemory, pillarSpeed, pillarFocus, pillarReflex
    case noDataYetTitle, noDataYetBody

    // Practice Screen
    case practiceTitle
    case practiceSubtitle
    case freeRunsLeftFormat
    case unlimitedActiveFormat
    case startPractice
    case watchAdUnlockUnlimited
    case adNotReadyFallback

    // Settings Screen
    case languageSection
    case preferencesSection
    case hapticsToggle
    case soundToggle
    case musicToggle
    case soundtrackLabel
    case soundtrackAuto
    case dailyReminderToggle
    case reminderTimeLabel
    case reminderNotifTitle
    case reminderNotifBody
    case privacySection
    case manageAdConsent
    case privacyPolicyLink
    case supportLink
    case aboutFooter

    // Onboarding & Mastery
    case welcomeSubtitle
    case welcomePillar1Title, welcomePillar1Body
    case welcomePillar2Title, welcomePillar2Body
    case welcomePillar3Title, welcomePillar3Body
    case welcomeBeginCTA
    case rankLabelFormat
    case xpProgressFormat
    case maxRankBadge
    case archetypeBalanced, archetypeMemory, archetypeMath, archetypeFocus, archetypeReflex
}

enum L10n {
    static func t(_ key: L10nKey, _ lang: AppLanguage) -> String {
        let entry = table[key] ?? ("", "", "", "")
        switch lang {
        case .en: return entry.0
        case .ja: return entry.1
        case .zhHant: return entry.2
        case .zhHans: return entry.3
        }
    }

    static func f(_ key: L10nKey, _ lang: AppLanguage, _ args: CVarArg...) -> String {
        String(format: t(key, lang), arguments: args)
    }

    // Tuple order: (en, ja, zh-Hant, zh-Hans)
    private static let table: [L10nKey: (String, String, String, String)] = [
        .tabToday: ("Today", "今日", "今日", "今日"),
        .tabStats: ("Stats", "統計", "統計", "统计"),
        .tabPractice: ("Practice", "練習", "練習", "练习"),
        .settingsTitle: ("Settings", "設定", "設定", "设置"),
        .done: ("Done", "完了", "完成", "完成"),
        .close: ("Close", "閉じる", "關閉", "关闭"),
        .backToToday: ("Back to Today", "今日に戻る", "返回今日", "返回今日"),
        .sponsoredAd: ("Sponsored · Ad", "広告 · スポンサー", "贊助廣告", "赞助广告"),

        .dailyRitual: ("DAILY RITUAL", "今日の脳トレ", "每日鍛鍊", "每日训练"),
        .todaysWorkoutTitle: ("Today's 4-Min Workout", "今日の4分間トレーニング", "今日 4 分鐘腦力訓練", "今日 4 分钟脑力训练"),
        .dailyCompleteTitle: ("Daily Ritual Complete", "今日のトレーニング完了", "今日鍛鍊已完成", "今日训练已完成"),
        .brainIndex: ("Brain Index", "ブレイン指数", "腦力指數", "脑力指数"),
        .vsYesterday: ("%@ vs yesterday", "前日比 %@", "較昨日 %@", "较昨日 %@"),
        .readyForFirst: ("4 quick rounds · Offline", "4種目・オフライン対応", "4 個關卡・完全離線", "4 个关卡・完全离线"),
        .startDailyWorkout: ("Start Daily Workout", "今日の脳トレを始める", "開始每日鍛鍊", "开始每日训练"),
        .playAgainDaily: ("Review Today's Card", "今日の結果を見る", "查看今日成績卡", "查看今日成绩卡"),
        .cognitiveTraining: ("Cognitive Training", "トレーニング種目", "認知訓練項目", "认知训练项目"),
        .fourModules: ("4 modules", "4種目", "4 個項目", "4 个项目"),
        .practiceBadge: ("Practice", "練習", "練習", "练习"),
        .daysStreakSuffix: ("%d Days", "%d日連続", "連續 %d 天", "连续 %d 天"),
        .freeNoSubscription: ("100% Free · Ad-Supported", "完全無料・サブスクなし", "完全免費・無須訂閱", "完全免费・无订阅"),

        .gameMemoryTitle: ("Memory Matrix", "記憶マトリクス", "記憶矩陣", "记忆矩阵"),
        .gameMemoryDesc: ("Recall tiles in exact order on an expanding grid", "光った順番通りにマスを再現", "依序還原亮起方格的正確順序", "按顺序还原亮起方格的正确顺序"),
        .gameMathTitle: ("Speed Math", "スピード暗算", "極速心算", "极速心算"),
        .gameMathDesc: ("Solve rapid equations to build your combo", "制限時間内に素早く計算してコンボ", "限時快速心算累積連擊倍數", "限时快速心算累积连击倍数"),
        .gameStroopTitle: ("Color Trap", "カラー錯覚", "色彩陷阱", "色彩陷阱"),
        .gameStroopDesc: ("Tap the ink color, ignoring the written word", "文字に惑わされずインクの色をタップ", "忽略文字含義，點擊字體顏色", "忽略文字含义，点击字体颜色"),
        .gameReflexTitle: ("Reflex Pulse", "反射パルス", "極速反應", "极速反应"),
        .gameReflexDesc: ("React in milliseconds and avoid decoy signals", "緑で即タップ、赤のフェイクは我慢", "綠燈瞬間點擊，避開紅色干擾", "绿灯瞬间点击，避开红色干扰"),

        .levelPrefix: ("Level %d", "Lv.%d", "等級 %d", "等级 %d"),
        .ptsSuffix: ("%d pts", "%d 点", "%d 分", "%d 分"),
        .accSuffix: ("%d%% acc", "正答 %d%%", "正確率 %d%%", "正确率 %d%%"),
        .msSuffix: ("%d ms", "%d ms", "%d ms", "%d ms"),
        .bestPrefix: ("Best: %@", "最高: %@", "最佳：%@", "最佳：%@"),
        .notPlayedYet: ("Not played yet", "未プレイ", "尚未遊玩", "尚未游玩"),

        .roundOfFormat: ("Round %d of 4 · %@", "第%d/4種目 · %@", "第 %d/4 關 · %@", "第 %d/4 关 · %@"),
        .scoreLabel: ("Score", "スコア", "分數", "分数"),
        .streakFormat: ("%dx Streak", "%d連続", "%dx 連勝", "%dx 连胜"),
        .comboFormat: ("Combo x%d", "コンボ x%d", "連擊 x%d", "连击 x%d"),
        .readyGo: ("Focus", "集中", "專注", "专注"),
        .timesUp: ("Time's Up", "タイムアップ", "時間到", "时间到"),
        .roundComplete: ("Round Complete", "ラウンド完了", "本關完成", "本关完成"),
        .nextRound: ("Next Round", "次の種目へ", "下一關", "下一关"),

        .memoryWatchPattern: ("Watch the exact order", "光る順番を覚えて", "記住亮起的順序", "记住亮起的顺序"),
        .memoryRecallTilesFormat: ("Tap in order (%d tiles)", "順番通りに%d個タップ", "依序點擊 %d 個方格", "按顺序点击 %d 个方格"),
        .memoryCorrect: ("Clean recall", "完璧！", "記憶完美", "记忆完美"),
        .memoryWrong: ("Pattern missed", "惜しい！", "差一點", "差一点"),
        .rewardedHintCTA: ("Need a peek? Watch ad for +1 Hint", "ヒントを見る（短い広告）", "偷看一眼？看廣告獲 +1 提示", "偷看一眼？看广告获 +1 提示"),

        .mathPromptHint: ("Pick the exact answer", "正しい答えを選んで", "選出正確答案", "选出正确答案"),
        .rewardedTimeCTA: ("Watch short ad for +15s Bonus", "短い広告で +15秒延長", "看短廣告加時 +15 秒", "看短广告加时 +15 秒"),

        .stroopInstruction: ("Tap the INK color, not the word", "文字ではなく「インクの色」をタップ", "點擊「字體顏色」，別看文字", "点击「字体颜色」，别看文字"),
        .colorRed: ("RED", "あか", "紅", "红"),
        .colorBlue: ("BLUE", "あお", "藍", "蓝"),
        .colorGreen: ("GREEN", "みどり", "綠", "绿"),
        .colorOchre: ("GOLD", "きいろ", "黃", "黄"),
        .rewardedSecondChanceCTA: ("Watch ad · +15s Focus Boost", "広告を見て +15秒ブースト", "看廣告獲 +15 秒專注加時", "看广告获 +15 秒专注加时"),

        .reflexWait: ("Hold steady...", "待って...", "保持專注…", "保持专注…"),
        .reflexTapNow: ("TAP NOW", "今すぐタップ！", "立刻點擊！", "立刻点击！"),
        .reflexDontTap: ("HOLD! DECOY", "待て！フェイク", "別點！干擾", "别点！干扰"),
        .reflexTooEarly: ("Too early (+120ms)", "フライング (+120ms)", "太早了 (+120ms)", "太早了 (+120ms)"),
        .reflexDecoyPenalty: ("Caught by decoy (+150ms)", "フェイク反応 (+150ms)", "誤觸干擾 (+150ms)", "误触干扰 (+150ms)"),
        .reflexTrialFormat: ("Trial %d of 5", "%d / 5 回目", "第 %d / 5 次", "第 %d / 5 次"),
        .reflexAvgLabel: ("Avg Reaction", "平均反応", "平均反應", "平均反应"),
        .rewardedRetryTrialCTA: ("Watch ad · Redo Slowest Trial", "広告を見て最遅タイムを再挑戦", "看廣告重測最慢一次", "看广告重测最慢一次"),

        .dailyRitualComplete: ("Daily Ritual Complete", "今日の脳トレ完了", "每日鍛鍊完成", "每日训练完成"),
        .dayStampFormat: ("DAY %d", "%d日目", "第 %d 天", "第 %d 天"),
        .shareDailyCard: ("Share Daily Card", "結果カードをシェア", "分享今日成績卡", "分享今日成绩卡"),
        .rewardedRetryDailyCTA: ("Watch Ad · Retry for Higher Score", "広告を見てハイスコア再挑戦", "看廣告・重挑今日更高分", "看广告・重挑今日更高分"),
        .shareCardFooter: ("SHUNRO · Daily Brain", "SHUNRO · 毎日の脳トレ", "SHUNRO · 每日腦力", "SHUNRO · 每日脑力"),
        .shareMessageFormat: ("SHUNRO Day %d · Brain Index %d/1000", "SHUNRO %d日目 · ブレイン指数 %d/1000", "SHUNRO 第 %d 天 · 腦力指數 %d/1000", "SHUNRO 第 %d 天 · 脑力指数 %d/1000"),

        .statsTitle: ("Stats", "統計", "統計數據", "统计数据"),
        .sevenDayIndex: ("7-DAY BRAIN INDEX", "7日間のブレイン指数", "近 7 日腦力指數", "近 7 日脑力指数"),
        .avgSuffix: ("Avg", "平均", "平均", "平均"),
        .thisWeekDeltaFormat: ("%@ this week", "今週 %@", "本週 %@", "本周 %@"),
        .cognitiveBalance: ("Cognitive Balance", "認知バランス", "認知能力平衡", "认知能力平衡"),
        .scoreScaleLabel: ("0–100 SCALE", "100点満点", "滿分 100", "满分 100"),
        .ritualStreak: ("Ritual Streak", "継続ストリーク", "連續鍛鍊紀錄", "连续训练记录"),
        .bestStreakFormat: ("%d Day Streak · Best %d", "%d日連続 · 最高 %d日", "連續 %d 天 · 最佳 %d 天", "连续 %d 天 · 最佳 %d 天"),
        .twentyEightDays: ("28 DAYS", "28日間", "近 28 天", "近 28 天"),
        .lessLabel: ("Less", "少", "少", "少"),
        .moreLabel: ("More", "多", "多", "多"),
        .pillarMemory: ("Memory", "記憶力", "記憶力", "记忆力"),
        .pillarSpeed: ("Speed", "計算速度", "計算速度", "计算速度"),
        .pillarFocus: ("Focus", "注意力", "專注力", "专注力"),
        .pillarReflex: ("Reflex", "反射神経", "反應力", "反应力"),
        .noDataYetTitle: ("Complete your first ritual", "最初の脳トレを完了しよう", "完成你的第一次鍛鍊", "完成你的第一次训练"),
        .noDataYetBody: ("Your 7-day trend and cognitive balance appear here after today's 4-minute session.", "今日の4分間トレーニングを終えるとグラフが表示されます。", "完成今日 4 分鐘訓練後，這裡會顯示趨勢圖與能力分佈。", "完成今日 4 分钟训练后，这里会显示趋势图与能力分布。"),

        .practiceTitle: ("Practice", "フリー練習", "自由練習", "自由练习"),
        .practiceSubtitle: ("Sharpen any cognitive pillar at your own pace.", "好きな種目を自由に集中トレーニング。", "依照自己的節奏強化單一認知項目。", "按照自己的节奏强化单一认知项目。"),
        .freeRunsLeftFormat: ("%d free runs left today", "本日の無料残り %d回", "今日剩餘 %d 次免費練習", "今日剩余 %d 次免费练习"),
        .unlimitedActiveFormat: ("Unlimited unlocked (%dh left)", "無制限プレイ解放中（残り%d時間）", "無限練習已解鎖（剩 %d 小時）", "无限练习已解锁（剩 %d 小时）"),
        .startPractice: ("Play", "プレイ", "開始", "开始"),
        .watchAdUnlockUnlimited: ("Watch Ad · Unlock 24h Unlimited", "広告を見て24時間無制限を解放", "看廣告・解鎖 24 小時無限練習", "看广告・解锁 24 小时无限练习"),
        .adNotReadyFallback: ("Ad loading — unlocked this round for you!", "広告準備中のため今回分を解放しました", "廣告載入中，已先為您解鎖本次！", "广告加载中，已先为您解锁本次！"),

        .languageSection: ("Language", "言語", "語言", "语言"),
        .preferencesSection: ("Preferences", "環境設定", "偏好設定", "偏好设置"),
        .hapticsToggle: ("Tactile Haptics", "触覚フィードバック", "觸覺震動回饋", "触觉震动反馈"),
        .soundToggle: ("Sound Effects", "効果音", "音效回饋", "音效反馈"),
        .musicToggle: ("Ambient Zen Music", "禅アンビエントBGM", "禪意背景音樂", "禅意背景音乐"),
        .soundtrackLabel: ("Soundtrack", "サウンドトラック", "配樂曲目", "配乐曲目"),
        .soundtrackAuto: ("Auto Cycle (All)", "自動切替（全曲）", "自動輪播（全部）", "自动轮播（全部）"),
        .dailyReminderToggle: ("Daily Ritual Reminder", "毎日のリマインダー", "每日鍛鍊提醒", "每日训练提醒"),
        .reminderTimeLabel: ("Reminder Time", "通知時刻", "提醒時間", "提醒时间"),
        .reminderNotifTitle: ("Your 4-min SHUNRO ritual is ready", "今日の4分間脳トレの準備ができました", "今日 4 分鐘 SHUNRO 腦力鍛鍊已就緒", "今日 4 分钟 SHUNRO 脑力训练已就绪"),
        .reminderNotifBody: ("Keep your streak alive with today's shared daily set.", "ストリークを伸ばして今日のブレイン指数を記録しよう。", "保持連續紀錄，挑戰今天的每日腦力指數。", "保持连续记录，挑战今天的每日脑力指数。"),
        .privacySection: ("Privacy & Ads", "プライバシーと広告", "隱私與廣告", "隐私与广告"),
        .manageAdConsent: ("Manage Ad Consent", "広告の同意設定を管理", "管理廣告同意設定", "管理广告同意设置"),
        .privacyPolicyLink: ("Privacy Policy", "プライバシーポリシー", "隱私權政策", "隐私政策"),
        .supportLink: ("Support & Feedback", "サポート・お問い合わせ", "支援與意見回饋", "支持与反馈"),
        .aboutFooter: ("SHUNRO v1.0 · 100% Offline & Local Storage", "SHUNRO v1.0 · 完全オフライン・端末内保存", "SHUNRO v1.0 · 完全離線・本機儲存", "SHUNRO v1.0 · 完全离线・本地存储"),

        .welcomeSubtitle: ("A calm 4-minute daily ritual to sharpen memory, speed, focus, and reflex.", "記憶・暗算・集中・反射を磨く、1日4分の静かな脳トレ。", "每天 4 分鐘沉靜鍛鍊，全面磨練記憶、心算、專注與反應。", "每天 4 分钟沉静训练，全面磨练记忆、心算、专注与反应。"),
        .welcomePillar1Title: ("4 Timed Cognitive Drills", "4つのタイムアタック種目", "4 項限時認知訓練", "4 项限时认知训练"),
        .welcomePillar1Body: ("Ordered memory, rapid arithmetic, color traps, and millisecond reflex.", "順番記憶・スピード暗算・色彩錯覚・ミリ秒反射の4種目。", "順序記憶、極速心算、色彩陷阱與毫秒反應測試。", "顺序记忆、极速心算、色彩陷阱与毫秒反应测试。"),
        .welcomePillar2Title: ("Mastery Ranks & Tactile Feedback", "段位システム＆心地よい操作感", "段位系統與觸覺回饋", "段位系统与触觉反馈"),
        .welcomePillar2Body: ("Earn XP daily from Initiate to Grandmaster with crisp haptics and tones.", "心地よい音と振動で毎日XPを積み上げ、師範を目指そう。", "搭配清脆音效與震動回饋，累積經驗晉升宗師。", "搭配清脆音效与震动反馈，累积经验晋升宗师。"),
        .welcomePillar3Title: ("100% Offline · No Account", "完全オフライン・登録不要", "完全離線・無須註冊", "完全离线・无需注册"),
        .welcomePillar3Body: ("Same daily challenge worldwide, saved privately on your device.", "毎日同じ問題に世界中で挑戦。記録はすべて端末内に保存。", "全球每日同步題目，所有紀錄安全保存在本機裝置。", "全球每日同步题目，所有记录安全保存在本机设备。"),
        .welcomeBeginCTA: ("Begin Day 1", "1日目を始める", "開始第 1 天", "开始第 1 天"),
        .rankLabelFormat: ("Rank %@ · %@", "%@段・%@", "%@ 階・%@", "%@ 阶・%@"),
        .xpProgressFormat: ("%d / %d XP", "%d / %d XP", "%d / %d XP", "%d / %d XP"),
        .maxRankBadge: ("MAX RANK", "最高段位", "最高段位", "最高段位"),
        .archetypeBalanced: ("Balanced Mind", "調和の知性", "均衡思維", "均衡思维"),
        .archetypeMemory: ("Iron Memory", "鉄壁の記憶", "鋼鐵記憶", "钢铁记忆"),
        .archetypeMath: ("Flash Calculator", "閃光の暗算", "閃電心算", "闪电心算"),
        .archetypeFocus: ("Unshakeable Focus", "不動の集中", "如山專注", "如山专注"),
        .archetypeReflex: ("Lightning Reflex", "電光石火", "電光反應", "电光反应")
    ]
}
