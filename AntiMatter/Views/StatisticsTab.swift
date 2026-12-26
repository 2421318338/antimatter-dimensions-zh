//
//  StatisticsTab.swift
//  AntiMatter
//
//  Statistics > Statistics general subtab. Mirrors `StatisticsTab.vue` —
//  sentence-form copy ("You have made a total of X antimatter."), colored
//  section headers per the web --color-* CSS variables, gated paragraphs
//  for Infinity / Eternity / Reality / Doomed Reality.
//
//  The old key/value `StatRow` rendering + inline Speedrun section + Max
//  All button were dropped 2026-05 when the full Vue port landed. Speedrun
//  now lives in its own `.speedrunMilestones` subtab. Per-tick text reads
//  use plain SwiftUI `Text` — Statistics is a cold tab, and if profiling
//  later shows `ResolvedTextFilter` cost on this surface, escalate to
//  per-line Equatable view skips before CATextLayer.
//

import SwiftUI

struct StatisticsTab: View {
    let engine: GameEngine

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                StatisticsGeneralSection(engine: engine)
                StatisticsMatterScaleSection(engine: engine)
                StatisticsNewsSection(engine: engine)

                if engine.gameState.statistics.infinityUnlocked {
                    StatisticsInfinitySection(engine: engine)
                }
                if engine.gameState.statistics.eternityUnlocked {
                    StatisticsEternitySection(engine: engine)
                }
                if engine.gameState.statistics.realityUnlocked {
                    StatisticsRealitySection(engine: engine)
                }
                if engine.gameState.statistics.isDoomed {
                    StatisticsDoomedSection(engine: engine)
                }
                PhoneTabBarSpacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
    }
}

// MARK: - General

private struct StatisticsGeneralSection: View {
    let engine: GameEngine

    var body: some View {
        let stats = engine.gameState.statistics
        let saveDate = Date(timeIntervalSince1970: stats.saveCreatedTime / 1000)
            .formatted(date: .abbreviated, time: .shortened)
        StatsSectionContainer(title: "综合", color: .white) {
            StatsLine("你累计制造了 \(stats.totalAntimatter) 反物质。")
            StatsLine("你的实际游玩时间为 \(stats.realTimePlayed)。")
            if let totalGameTime = stats.totalTimePlayedGameTime {
                StatsLine("你的存在已跨越 \(totalGameTime) 的时间。（游戏时间）")
            }
            StatsLine("你的存档创建于 \(saveDate)（\(stats.saveAge)前）。")

            if stats.fullGameCompletions > 0, let total = stats.fullTimePlayed {
                Text(verbatim: "")
                    .frame(height: 6)
                let times = "次"
                StatsLine("你已完整通关整个游戏 \(stats.fullGameCompletions) \(times)。")
                    .fontWeight(.semibold)
                StatsLine("你在所有周目中累计游玩了 \(total)。")
                    .fontWeight(.semibold)
            }
        }
    }
}

// MARK: - Matter Scale

private struct StatisticsMatterScaleSection: View {
    let engine: GameEngine

    var body: some View {
        let lines = engine.gameState.statistics.matterScale
        // Fixed height: the matter-scale strings change length every tick
        // ("3 seconds" → "1 minute, 5 seconds" → "1 hour", etc.). On narrow
        // iPhone widths those length changes flip the line-wrap count for
        // a Text, growing/shrinking the VStack. Without a fixed reservation
        // every section below this one (Infinity / Eternity / Reality) jitters
        // each tick. Mirrors web's `.c-matter-scale-container { height: 5rem }`
        // with a slightly larger reservation to absorb iPhone wrapping.
        VStack(spacing: 4) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(verbatim: line)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
        }
        .frame(height: 110, alignment: .center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .padding(.horizontal, 14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        // Belt-and-suspenders: if a worst-case multi-line message exceeds the
        // reservation, clip rather than letting it push siblings.
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - News + secret achievements

private struct StatisticsNewsSection: View {
    let engine: GameEngine

    var body: some View {
        let stats = engine.gameState.statistics
        StatsSectionContainer(title: nil, color: .white) {
            let newsTotal = "条新闻消息"
            StatsLine("你总共看过 \(stats.totalNews) \(newsTotal)。")
            let newsUnique = "条不重复的新闻消息"
            StatsLine("你看过 \(stats.uniqueNews) \(newsUnique)。")
            let secretLabel = "个秘密成就"
            StatsLine("你解锁了 \(stats.secretAchievementCount) \(secretLabel)。")
            if stats.paperclips > 0 {
                let clip = "个无用的回形针"
                StatsLine("你有 \(stats.paperclips) \(clip)。")
            }
        }
    }
}

// MARK: - Infinity

private struct StatisticsInfinitySection: View {
    let engine: GameEngine

    var body: some View {
        let stats = engine.gameState.statistics
        StatsSectionContainer(title: "无限", color: GameColor.infinity) {
            if let count = stats.infinityCount {
                let suffix = stats.eternityUnlocked ? "（本次永恒）" : ""
                StatsLine("你拥有 \(count) 次无限\(suffix)。")
            } else {
                let suffix = stats.eternityUnlocked ? "（本次永恒）" : ""
                StatsLine("你还没有进行过无限\(suffix)。")
            }
            if let banked = stats.bankedInfinities {
                StatsLine("你存有 \(banked) 次无限。")
            }
            if let best = stats.bestInfinityTime {
                StatsLine("你最快的无限用时为 \(best)。")
            } else {
                let suffix = stats.eternityUnlocked ? "（本次永恒）" : ""
                StatsLine("你还没有最快的无限记录\(suffix)。")
            }
            if let current = stats.thisInfinityTime {
                if let real = stats.thisInfinityRealTime {
                    StatsLine("你已在此次无限中花费 \(current)。（现实时间 \(real)）")
                } else {
                    StatsLine("你已在此次无限中花费 \(current)。")
                }
            }
            if let rate = stats.bestIPPerMin {
                let suffix = stats.eternityUnlocked
                    ? "你本次永恒中每分钟无限点数的最高记录为 \(rate)。"
                    : "你每分钟无限点数的最高记录为 \(rate)。"
                StatsLine(suffix)
            }
        }
    }
}

// MARK: - Eternity

private struct StatisticsEternitySection: View {
    let engine: GameEngine

    var body: some View {
        let stats = engine.gameState.statistics
        StatsSectionContainer(title: "永恒", color: GameColor.eternity) {
            if let count = stats.eternityCount {
                let suffix = stats.realityUnlocked ? "（本次现实）" : ""
                StatsLine("你拥有 \(count) 次永恒\(suffix)。")
            }
            // Projected banked on next Eternity.
            if let projected = stats.projectedBankedOnEternity {
                if let rate = stats.projectedBankedRatePerMin {
                    StatsLine("你将在永恒时获得 \(projected)（每分钟 \(rate)）。")
                } else {
                    StatsLine("你将在永恒时获得 \(projected)。")
                }
            } else if stats.bankedInfinities != nil {
                StatsLine("你在永恒时不会获得存留的无限。")
            }
            if let best = stats.bestEternityTime {
                StatsLine("你最快的永恒用时为 \(best)。")
            } else {
                let suffix = stats.realityUnlocked ? "（本次现实）" : ""
                StatsLine("你还没有最快的永恒记录\(suffix)。")
            }
            if let current = stats.thisEternityTime {
                if let real = stats.thisEternityRealTime {
                    StatsLine("你已在此次永恒中花费 \(current)。（现实时间 \(real)）")
                } else {
                    StatsLine("你已在此次永恒中花费 \(current)。")
                }
            }
            if let rate = stats.bestEPPerMin {
                let suffix = stats.realityUnlocked
                    ? "你本次现实中每分钟永恒点数的最高记录为 \(rate)。"
                    : "你每分钟永恒点数的最高记录为 \(rate)。"
                StatsLine(suffix)
            }
        }
    }
}

// MARK: - Reality

private struct StatisticsRealitySection: View {
    let engine: GameEngine

    var body: some View {
        let stats = engine.gameState.statistics
        let isDoomed = stats.isDoomed
        let titleColor: Color = isDoomed ? GameColor.pelle : GameColor.reality
        let title = isDoomed ? "末日现实" : "现实"
        StatsSectionContainer(title: title, color: titleColor) {
            if let count = stats.realityCount {
                let label = "次现实"
                StatsLine("你拥有 \(count) \(label)。")
            }
            if let best = stats.bestRealityTime {
                StatsLine("你以游戏时间计算最快的现实用时为 \(best)。")
            }
            if let best = stats.bestRealityRealTime {
                StatsLine("你以现实时间计算最快的现实用时为 \(best)。")
            }
            if let current = stats.thisRealityTime, let real = stats.thisRealityRealTime {
                let label = isDoomed ? "末日决战" : "现实"
                let line = "你已在此\(label)中花费 \(current)。（现实时间 \(real)）"
                if isDoomed {
                    StatsLine(line).foregroundStyle(GameColor.pelle)
                } else {
                    StatsLine(line)
                }
            }
            if let rate = stats.bestRMPerMin {
                StatsLine("你每分钟现实机器的最高记录为 \(rate)。")
            }
            if let rarity = stats.bestGlyphRarity {
                StatsLine("你最佳的符文稀有度为 \(rarity)。")
            }
        }
    }
}

// MARK: - Doom standalone block

private struct StatisticsDoomedSection: View {
    let engine: GameEngine

    var body: some View {
        let stats = engine.gameState.statistics
        if let real = stats.realTimeDoomed {
            StatsSectionContainer(title: nil, color: GameColor.pelle) {
                StatsLine("你已处于末日现实 \(real)（现实时间）。")
                    .foregroundStyle(GameColor.pelle)
            }
        }
    }
}

// MARK: - Reusable components

/// Section container with optional colored title above an indented body.
struct StatsSectionContainer<Content: View>: View {
    let title: String?
    let color: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(verbatim: title)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 4) {
                content
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Wrapper for a single sentence-form stats line — uses interpolated
/// `Text` so values appear inline rather than right-aligned in a column.
/// Does NOT use a localizable-string call-site (the strings carry runtime
/// values from the JS side that aren't extractable). Localization audit
/// follow-up if the rest of the catalog ever covers this surface.
struct StatsLine: View {
    private let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(verbatim: text)
            .font(.subheadline)
            .foregroundStyle(.white)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}
