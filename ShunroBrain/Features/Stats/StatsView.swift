import Charts
import SwiftUI

struct StatsView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(ShunroStore.self) private var store

    let onOpenSettings: () -> Void

    private var lang: AppLanguage { languageManager.current }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: ShunroSpacing.lg) {
                topBar
                headerRow

                if store.records.isEmpty {
                    emptyStateCard
                } else {
                    sevenDayChartCard
                    cognitiveBalanceCard
                }

                ritualStreakCard
            }
            .padding(.horizontal, ShunroSpacing.lg)
            .padding(.top, ShunroSpacing.sm)
            .padding(.bottom, ShunroSpacing.lg)
        }
        .background(ShunroColor.washi)
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            ShunroLogoMark(size: 24)
            Text("SHUNRO")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .tracking(0.5)
                .foregroundStyle(ShunroColor.sumi)
            Spacer()
            Button {
                HapticsEngine.tap()
                onOpenSettings()
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(ShunroColor.sumi)
                    .frame(width: 40, height: 40)
            }
        }
    }

    private var headerRow: some View {
        HStack(alignment: .center) {
            Text(L10n.t(.statsTitle, lang))
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(ShunroColor.sumi)

            Spacer()

            Button {
                HapticsEngine.tap()
                languageManager.cycleLanguage()
            } label: {
                Text("EN / 日本語 / 中文 · \(lang.shortBadge)")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(ShunroColor.sumi)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(ShunroColor.surface)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(ShunroColor.hairline, lineWidth: 1))
            }
            .buttonStyle(ShunroPressButtonStyle())
        }
    }

    private var emptyStateCard: some View {
        ShunroCard(padding: 24) {
            VStack(spacing: 10) {
                Image(systemName: "chart.xyaxis.line")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(ShunroColor.vermilion)
                Text(L10n.t(.noDataYetTitle, lang))
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(ShunroColor.sumi)
                Text(L10n.t(.noDataYetBody, lang))
                    .font(.system(size: 14, weight: .regular, design: .rounded))
                    .foregroundStyle(ShunroColor.muted)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
    }

    private var sevenDayChartCard: some View {
        let points = store.last7DaysSeries(lang: lang)
        let plotted = points.compactMap { pt -> (String, Int)? in
            guard let score = pt.score else { return nil }
            return (pt.label, score)
        }

        return ShunroCard(padding: 20) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.t(.sevenDayIndex, lang))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(0.8)
                            .foregroundStyle(ShunroColor.muted)

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(store.sevenDayAverage)")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(ShunroColor.sumi)
                            Text(L10n.t(.avgSuffix, lang))
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundStyle(ShunroColor.muted)
                        }
                    }

                    Spacer()

                    if let pct = store.weekOverWeekPercent {
                        let signed = String(format: "%+.1f%%", pct)
                        HStack(spacing: 4) {
                            Image(systemName: pct >= 0 ? "arrow.up.right" : "arrow.down.right")
                                .font(.system(size: 11, weight: .bold))
                            Text(L10n.f(.thisWeekDeltaFormat, lang, signed))
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(pct >= 0 ? ShunroColor.sage : ShunroColor.vermilion)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(pct >= 0 ? ShunroColor.sageTint : ShunroColor.vermilionTint)
                        .clipShape(Capsule())
                    }
                }

                Chart {
                    ForEach(Array(points.enumerated()), id: \.offset) { idx, point in
                        if let score = point.score {
                            AreaMark(
                                x: .value("Day", idx),
                                y: .value("Score", score)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [ShunroColor.vermilion.opacity(0.22), ShunroColor.vermilion.opacity(0.01)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            LineMark(
                                x: .value("Day", idx),
                                y: .value("Score", score)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(ShunroColor.vermilion)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))

                            PointMark(
                                x: .value("Day", idx),
                                y: .value("Score", score)
                            )
                            .foregroundStyle(ShunroColor.vermilion)
                            .symbolSize(34)
                        }
                    }
                }
                .chartYScale(domain: 0...1000)
                .chartYAxis(.hidden)
                .chartXAxis {
                    AxisMarks(values: Array(0..<points.count)) { value in
                        if let i = value.as(Int.self), i < points.count {
                            AxisValueLabel {
                                Text(points[i].label)
                                    .font(.system(size: 11, weight: i == points.count - 1 ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(i == points.count - 1 ? ShunroColor.vermilion : ShunroColor.muted)
                            }
                        }
                    }
                }
                .frame(height: plotted.isEmpty ? 40 : 140)
            }
        }
    }

    private var cognitiveBalanceCard: some View {
        let bars: [(String, Int, Color)] = [
            (L10n.t(.pillarMemory, lang), store.pillarPercent(for: .memoryMatrix), ShunroColor.vermilion),
            (L10n.t(.pillarSpeed, lang), store.pillarPercent(for: .speedMath), ShunroColor.sage),
            (L10n.t(.pillarFocus, lang), store.pillarPercent(for: .colorTrap), ShunroColor.indigo),
            (L10n.t(.pillarReflex, lang), store.pillarPercent(for: .reflexPulse), ShunroColor.ochre)
        ]

        return ShunroCard(padding: 20) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(L10n.t(.cognitiveBalance, lang))
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(ShunroColor.sumi)
                    Spacer()
                    Text(L10n.t(.scoreScaleLabel, lang))
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(0.8)
                        .foregroundStyle(ShunroColor.muted)
                }

                VStack(spacing: 14) {
                    ForEach(bars, id: \.0) { title, value, color in
                        VStack(spacing: 6) {
                            HStack {
                                Text(title)
                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                                    .foregroundStyle(ShunroColor.sumi)
                                Spacer()
                                Text("\(value)")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(ShunroColor.sumi)
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(ShunroColor.surfaceSubtle)
                                        .frame(height: 8)
                                    Capsule()
                                        .fill(color)
                                        .frame(width: max(8, geo.size.width * CGFloat(value) / 100.0), height: 8)
                                }
                            }
                            .frame(height: 8)
                        }
                    }
                }
            }
        }
    }

    private var ritualStreakCard: some View {
        let cells = store.heatmap28Days
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 7)

        return ShunroCard(padding: 20) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.t(.ritualStreak, lang))
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(ShunroColor.sumi)
                        Text(L10n.f(.bestStreakFormat, lang, store.currentStreak, store.bestStreak))
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(ShunroColor.muted)
                    }
                    Spacer()
                    Image(systemName: "flame.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(ShunroColor.vermilion)
                }

                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(cells) { cell in
                        Circle()
                            .fill(heatmapColor(for: cell.intensity))
                            .aspectRatio(1, contentMode: .fit)
                            .overlay(
                                Circle()
                                    .stroke(cell.isToday ? ShunroColor.vermilion : Color.clear, lineWidth: 2)
                                    .padding(-2)
                            )
                    }
                }
                .padding(.vertical, 4)

                HStack {
                    Text(L10n.t(.twentyEightDays, lang))
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(ShunroColor.muted)

                    Spacer()

                    HStack(spacing: 5) {
                        Text(L10n.t(.lessLabel, lang))
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(ShunroColor.muted)
                        ForEach(0...3, id: \.self) { level in
                            Circle()
                                .fill(heatmapColor(for: level))
                                .frame(width: 9, height: 9)
                        }
                        Text(L10n.t(.moreLabel, lang))
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(ShunroColor.muted)
                    }
                }
            }
        }
    }

    private func heatmapColor(for intensity: Int) -> Color {
        switch intensity {
        case 0: return ShunroColor.surfaceSubtle
        case 1: return ShunroColor.vermilion.opacity(0.35)
        case 2: return ShunroColor.vermilion.opacity(0.68)
        default: return ShunroColor.vermilion
        }
    }
}
