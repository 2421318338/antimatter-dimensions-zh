//
//  AchievementsTab.swift
//  AntiMatter
//
//  Achievement grid — 18 rows x 8 columns of achievement tiles
//  with artwork, ID numbers, star indicators, and header info.
//

import SwiftUI

struct AchievementsTab: View {
    let engine: GameEngine

    @Environment(\.layoutMetrics) private var metrics

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                AchievementsHeaderSection(engine: engine)
                    .padding(.horizontal)
                AchievementsGridSection(engine: engine)
                    // No horizontal padding — grid spans edge-to-edge for
                    // the largest possible tile size on narrow screens.
            }
            .padding(.vertical)
            .padding(.bottom, metrics.isCompact ? 100 : 0)
        }
    }
}

// MARK: - Header

private struct AchievementsHeaderSection: View {
    let engine: GameEngine

    var body: some View {
        let state = engine.gameState
        let achievements = state.achievements
        let achievementPower = state.achievementPower
        let unlockedCount = achievements.filter(\.isUnlocked).count
        let timer = state.achievementTimer
        VStack(spacing: 8) {
            if engine.pelleDoomed {
                PelleSimpleDisabledBanner(
                    text: "在末日状态下，成就倍率和大多数成就奖励均被禁用。"
                )
            }
            Text("成就：\(unlockedCount) / \(achievements.count)")
                .font(.title3.weight(.medium))

            Text("成就提供以下倍率：")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            // Mirrors web `NormalAchievementsTab.vue` `boostText` — the
            // Antimatter Dimensions line is always shown; Infinity / Time
            // are appended in-line as they unlock; Tachyon Particles, Black
            // Hole Power, and Time Theorem production are separate lines
            // gated on later milestones.
            VStack(spacing: 2) {
                Text("\(dimensionList(state))维度：\(achievementPower)")
                    .font(.subheadline.weight(.semibold))
                if state.achMultToTP, !state.achTPMultiplier.isEmpty {
                    Text("超光速粒子：\(state.achTPMultiplier)")
                        .font(.subheadline.weight(.semibold))
                }
                if state.achMultToBH {
                    Text("黑洞能量：\(achievementPower)")
                        .font(.subheadline.weight(.semibold))
                }
                if state.achMultToTT {
                    Text("时间定理产量：\(achievementPower)")
                        .font(.subheadline.weight(.semibold))
                }
            }
            .multilineTextAlignment(.center)

            HStack(spacing: 4) {
                Text("带有")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Image(systemName: "star.fill")
                    .font(.caption)
                    .foregroundStyle(.yellow)
                Text("图标的成就还会额外给予奖励。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if timer.isVisible {
                AutoAchieveSection(timer: timer, engine: engine)
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// "Antimatter" → "Antimatter and Infinity" → "Antimatter, Infinity, and Time".
    /// Mirrors `makeEnumeration` from web's `NormalAchievementsTab.vue`.
    private func dimensionList(_ state: GameState) -> String {
        var parts = ["反物质"]
        if state.achMultToIDS { parts.append("无限") }
        if state.achMultToTDS { parts.append("时间") }
        switch parts.count {
        case 1: return parts[0]
        case 2: return "\(parts[0])和\(parts[1])"
        default:
            let head = parts.dropLast().joined(separator: "、")
            return "\(head)和\(parts.last!)"
        }
    }
}

/// Auto-achieve toggle + countdown blurbs. Mirrors `NormalAchievementsTab.vue`
/// lines 139-176. Visible only post-Reality and while Perk 205 is unbought.
private struct AutoAchieveSection: View {
    let timer: AchievementTimerState
    let engine: GameEngine

    var body: some View {
        VStack(spacing: 6) {
            Toggle(isOn: Binding(
                get: { timer.isAutoActive },
                set: { engine.setAutoAchieve($0) }
            )) {
                Text("自动成就")
                    .font(.subheadline.weight(.medium))
            }
            .toggleStyle(.switch)
            .tint(.green)
            .frame(maxWidth: 320)

            if timer.missingCount > 0 {
                if timer.nextSeconds > 0 {
                    Text(nextLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    Text("启用自动成就后，将立即自动获得下一个未解锁的成就。（从左到右、从上到下）")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                if timer.totalSeconds > 0 {
                    Text(totalLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .padding(.top, 4)
    }

    private var nextLine: String {
        let suffix = timer.isAutoActive ? "" : "（开启自动成就后）"
        return "在 \(timer.nextCountdownText)\(suffix) 后自动获得下一个缺失成就。（从左到右、从上到下）"
    }

    private var totalLine: String {
        let tail = timer.isAutoActive ? "保持开启" : "开启"
        return "若自动成就\(tail)，你将在 \(timer.totalCountdownText) 后重新获得所有剩余成就。"
    }
}

// MARK: - Grid

private struct AchievementsGridSection: View {
    let engine: GameEngine

    var body: some View {
        let achievements = engine.gameState.achievements
        let rows = Dictionary(grouping: achievements, by: \.row)
            .sorted { $0.key < $1.key }
            .map { $0.value.sorted { $0.column < $1.column } }
        VStack(spacing: 4) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                let allUnlocked = !row.isEmpty && row.allSatisfy(\.isUnlocked)
                HStack(spacing: 4) {
                    ForEach(row) { achievement in
                        AchievementCell(achievement: achievement, engine: engine)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(2)
                .background(
                    // Mirrors web `.c-achievement-grid__row--completed` —
                    // solid dark green backdrop behind a fully-unlocked row.
                    RoundedRectangle(cornerRadius: 6)
                        .fill(allUnlocked ? GameColor.achievementRowCompleted : .clear)
                )
            }
        }
    }
}
