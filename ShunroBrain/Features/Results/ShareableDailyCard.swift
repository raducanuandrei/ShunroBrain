import SwiftUI

struct ShareableDailyCard: View {
    let record: DailyRecord
    let streakCount: Int
    let deltaVsYesterday: Int?
    let lang: AppLanguage

    var body: some View {
        VStack(spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("SHUNRO")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(ShunroColor.sumi)
                    Text(L10n.t(.brainIndex, lang))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(ShunroColor.muted)
                }

                Spacer()

                HankoStampBadge(text: L10n.f(.dayStampFormat, lang, max(1, streakCount)))
            }

            Divider().overlay(ShunroColor.hairline)

            VStack(spacing: 8) {
                let archetype = CognitiveArchetype.evaluate(record: record)
                HStack(spacing: 6) {
                    Image(systemName: archetype.systemImage)
                        .font(.system(size: 11, weight: .bold))
                    Text(archetype.title(lang))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(ShunroColor.indigo)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(ShunroColor.indigoTint)
                .clipShape(Capsule())

                Text("\(record.brainIndex)")
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(ShunroColor.sumi)

                if let delta = deltaVsYesterday {
                    let signed = delta >= 0 ? "+\(delta)" : "\(delta)"
                    Text(L10n.f(.vsYesterday, lang, signed))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(delta >= 0 ? ShunroColor.sage : ShunroColor.vermilion)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(delta >= 0 ? ShunroColor.sageTint : ShunroColor.vermilionTint)
                        .clipShape(Capsule())
                }
            }

            Divider().overlay(ShunroColor.hairline)

            let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
            LazyVGrid(columns: columns, spacing: 10) {
                metricTile(title: L10n.t(.pillarMemory, lang), value: GameType.memoryMatrix.formatMetric(record.memoryLevel, lang: lang))
                metricTile(title: GameType.speedMath.title(lang), value: "\(record.mathScore)")
                metricTile(title: GameType.colorTrap.title(lang), value: "\(record.stroopAccuracy)%")
                metricTile(title: L10n.t(.pillarReflex, lang), value: "\(record.reflexAvgMs)ms")
            }

            HStack {
                Text(L10n.t(.shareCardFooter, lang))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(ShunroColor.muted)

                Spacer()

                HStack(spacing: 6) {
                    Circle().fill(ShunroColor.vermilion).frame(width: 9, height: 9)
                    Circle().fill(ShunroColor.sage).frame(width: 9, height: 9)
                    Circle().fill(ShunroColor.indigo).frame(width: 9, height: 9)
                    Circle().fill(ShunroColor.sumi).frame(width: 9, height: 9)
                }
            }
            .padding(.top, 4)
        }
        .padding(22)
        .background(ShunroColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: ShunroRadius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ShunroRadius.lg, style: .continuous)
                .stroke(ShunroColor.hairline, lineWidth: 1)
        )
    }

    private func metricTile(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(ShunroColor.muted)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(ShunroColor.sumi)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(ShunroColor.washi)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(ShunroColor.hairline.opacity(0.8), lineWidth: 1)
        )
    }
}
