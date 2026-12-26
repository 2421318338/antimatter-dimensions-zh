//
//  PrestigeConfirmation.swift
//  AntiMatter
//
//  Native confirmation sheets for prestige resets — Dimension Boost,
//  Antimatter Galaxy, Big Crunch, and Dimensional Sacrifice.
//

import SwiftUI

extension PrestigeModal {
    var accentColor: Color {
        switch self {
        case .dimensionBoost: .orange
        case .galaxy: .blue
        case .bigCrunch: .cyan
        case .sacrifice: .orange
        case .replicantiGalaxy: .blue
        case .eternity: GameColor.eternity
        case .normalChallenge: .red
        case .infinityChallenge: GameColor.infinity
        case .eternityChallenge: GameColor.eternity
        case .exitChallenge: .green
        case .enterDilation, .exitDilation: GameColor.dilationGreen
        case .reality: GameColor.reality
        case .resetReality: GameColor.badPink
        case .teresaRun: GameColor.teresa
        case .effarigRun: GameColor.effarig
        case .enslavedRun: GameColor.enslaved
        case .vRun: GameColor.v
        case .raRun: GameColor.ra
        case .laitelaRun: GameColor.laitela
        case .awayProgress: .cyan
        case .glyphPurge, .deleteAllUnprotectedGlyphs, .deleteAllRejectedGlyphs: GameColor.reality
        }
    }
}

struct PrestigeConfirmation: View {
    let modal: PrestigeModal
    let engine: GameEngine
    @Environment(\.sidebarState) private var sidebar
    @State private var dontShowAgain = false

    private var state: GameState { engine.gameState }
    private var isAwayProgress: Bool {
        if case .awayProgress = modal { return true }
        return false
    }

    /// Title override for `.exitDilation` under doom. Mirrors `ExitDilationModal.vue`:
    /// "You cannot exit Dilation while Doomed" replaces the generic "Exit Time Dilation".
    private var resolvedTitle: String {
        if case .exitDilation = modal, engine.pelleDoomed {
            return "末日状态下无法退出膨胀"
        }
        return modal.title
    }

    /// Confirm-button label override for `.exitDilation` under doom: "Okay" instead
    /// of "Exit". Web `ExitDilationModal.vue.confirmText` does the same.
    private var resolvedConfirmLabel: String {
        if case .exitDilation = modal, engine.pelleDoomed {
            return "好的"
        }
        return modal.confirmButtonLabel
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    description
                    gains
                    dontShowToggle
                }
                .padding()
            }
            .adaptiveSheetTitle(resolvedTitle)
            .toolbar {
                if !isAwayProgress {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            engine.cancelPrestige()
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(resolvedConfirmLabel) {
                        if dontShowAgain {
                            engine.setConfirmation(modal.confirmationKey, enabled: false)
                        }
                        let wasInEC = engine.gameState.infinity.isInEternityChallenge
                        if modal.navigatesToDimensions {
                            sidebar?.selectSubtab(.antimatterDimensions, in: .dimensions, engine: engine)
                        }
                        engine.confirmPrestige()
                        // After EC eternity, navigate to Time Studies
                        if modal.id == "eternity" && wasInEC {
                            sidebar?.selectSubtab(.timeStudies, in: .eternity, engine: engine)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(modal.accentColor)
                }
            }
        }
        .presentationDetents([.medium])
    }

    /// The challenge info for the pending challenge, if any.
    private var challengeInfo: NormalChallengeInfo? {
        if case .normalChallenge(let id) = modal {
            return state.normalChallenges.challenges.first { $0.id == id }
        }
        return nil
    }

    private var bigCrunchStartingResources: String {
        var parts: [String] = []
        if let am = state.infinity.startingAM { parts.append("\(am) 反物质") }
        if state.infinity.startingBoosts > 0 {
            let n = state.infinity.startingBoosts
            parts.append("\(n) 次维度提升")
        }
        if state.infinity.startWithGalaxy { parts.append("1 个星系") }
        guard !parts.isEmpty else { return "" }
        if parts.count == 1 { return parts[0] }
        if parts.count == 2 { return "\(parts[0])和\(parts[1])" }
        return "\(parts.dropLast().joined(separator: "、"))以及\(parts.last!)"
    }

    private var icInfo: InfinityChallengeInfo? {
        if case .infinityChallenge(let id) = modal {
            return state.infinityChallenges.challenges.first { $0.id == id }
        }
        return nil
    }

    private var ecInfo: EternityChallengeInfo? {
        if case .eternityChallenge(let id) = modal {
            return state.eternityChallenges.challenges.first { $0.id == id }
        }
        return nil
    }

    /// Verb for glyph purge/delete confirmation bodies: Refine > Sacrifice > Delete.
    private var glyphVerb: String {
        let g = state.glyphsState
        if g.isRefining { return "精炼" }
        if g.sacrificeUnlocked { return "献祭" }
        return "Delete"
    }

    // MARK: - Description

    @ViewBuilder
    private var description: some View {
        switch modal {
        case .dimensionBoost:
            InfoRow(icon: "arrow.counterclockwise", color: .orange,
                    text: "这将重置你的反物质和反物质维度，但维度 1-4 将获得倍率提升。")

        case .galaxy:
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "arrow.counterclockwise", color: .blue,
                        text: "这将重置你的反物质、反物质维度、加速器升级和维度提升。")
                InfoRow(icon: "sparkles", color: .blue,
                        text: "作为回报，加速器升级将变得更强。")
            }

        case .bigCrunch:
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "infinity", color: GameColor.infinity,
                        text: "触发无限时，所有维度、维度提升和反物质星系都将重置。")
                if !engine.infinityUnlocked {
                    InfoRow(icon: "star", color: GameColor.infinity,
                            text: "作为回报，你获得 1 点无限点数（IP）。你可以用它购买无限标签页中的多个升级。")
                    InfoRow(icon: "chart.line.uptrend.xyaxis", color: GameColor.infinity,
                            text: "你还会获得 1 次无限，这是统计标签页中显示的数值。")
                }
            }

        case .sacrifice:
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "flame", color: .orange,
                        text: "献祭所有第 1 到第 7 反物质维度，永久提升第 8 反物质维度。")
            }

        case .replicantiGalaxy:
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "sparkles", color: .blue,
                        text: "复制器星系对加速器的提升与反物质星系相同。但它不会增加反物质星系的花费。")
                InfoRow(icon: "arrow.counterclockwise", color: .blue,
                        text: "它将 \(state.replicanti.galaxyResetText.lowercased())。")
            }

        case .eternity:
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "arrow.counterclockwise", color: GameColor.eternity,
                        text: "触发永恒时，除成就、挑战完成和无限升级外，一切都会重置。")
                InfoRow(icon: "star", color: GameColor.eternity,
                        text: "作为回报，你获得永恒点数（EP），可花费在强大的升级上。")
            }

        case .reality:
            VStack(alignment: .leading, spacing: 12) {
                // Reset warning
                InfoRow(icon: "arrow.counterclockwise", color: GameColor.reality,
                        text: "现实会重置所有永恒层进度（永恒次数、EP、时间研究、时间膨胀、永恒升级）。")
            }

        case .resetReality:
            let badPink = GameColor.badPink
            // Web `ResetRealityModal.vue:16` swaps the noun: "Armageddon"
            // when doomed, "Reality" otherwise. Pre-doom unchanged.
            let resetTerm = engine.pelleDoomed ? "末日决战" : "现实"
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "arrow.counterclockwise", color: badPink,
                        text: "这将重置你当前的 \(resetTerm)，且不会获得任何现实机器或符文。")
                InfoRow(icon: "exclamationmark.triangle", color: badPink,
                        text: "所有永恒层进度将丢失（永恒次数、EP、时间研究、时间膨胀）。")
            }

        case .teresaRun:
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "arrow.counterclockwise", color: GameColor.teresa,
                        text: "开始特蕾莎的现实。这会执行一个带有特蕾莎限制的现实重置。")
                InfoRow(icon: "sparkles", color: GameColor.teresa,
                        text: "奖励：符文献祭之力根据本次现实中获得的反物质提升。")
                if state.celestials.teresa.runCompleted {
                    InfoRow(icon: "gift", color: GameColor.teresa,
                            text: "当前奖励：符文献祭 \(state.celestials.teresa.runReward)")
                }
            }

        case .effarigRun:
            let eff = state.celestials.effarig
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "arrow.counterclockwise", color: GameColor.effarig,
                        text: "开始鹿颈长的现实。这会执行现实重置；维度倍率和加速器被膨胀，新符文等级受到上限限制。")
                if !eff.runDescription.isEmpty {
                    InfoRow(icon: "hourglass", color: GameColor.effarig, text: eff.runDescription)
                }
                InfoRow(icon: "dot.circle", color: GameColor.effarig,
                        text: "当前阶段：\(eff.currentStageName) — 新符文等级上限 \(eff.glyphLevelCap)。")
                if !eff.isRunning {
                    let unlocked = eff.runUnlocks.filter { $0.isUnlocked }.map { $0.label }.joined(separator: ", ")
                    if !unlocked.isEmpty {
                        InfoRow(icon: "gift", color: GameColor.effarig,
                                text: "目前已获得的奖励：\(unlocked)。")
                    }
                }
            }

        case .enslavedRun:
            let ens = state.celestials.enslaved
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "arrow.counterclockwise", color: GameColor.enslaved,
                        text: "执行现实重置并进入无名氏的现实。")
                ForEach(Array(ens.runDescription.enumerated()), id: \.offset) { _, line in
                    InfoRow(icon: "hourglass", color: GameColor.enslaved, text: line)
                }
                InfoRow(icon: "gift", color: GameColor.enslaved,
                        text: "奖励：解锁超立方体，让你提高无限维度上限。")
                if ens.isCompleted {
                    InfoRow(icon: "checkmark.circle", color: .green,
                            text: "你已经完成过此现实一次。")
                }
            }

        case .vRun:
            let v = state.celestials.v
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "arrow.counterclockwise", color: GameColor.v,
                        text: "执行现实重置并进入 V 的现实。")
                if !v.runDescription.isEmpty {
                    InfoRow(icon: "hourglass", color: GameColor.v, text: v.runDescription)
                }
                InfoRow(icon: "star", color: GameColor.v,
                        text: "完成 V-成就以获得空间定理。")
            }

        case .raRun:
            let r = state.celestials.ra
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "arrow.counterclockwise", color: GameColor.ra,
                        text: "执行现实重置并进入太阳神的现实。")
                if !r.runDescription.isEmpty {
                    InfoRow(icon: "hourglass", color: GameColor.ra, text: r.runDescription)
                }
                InfoRow(icon: "star.fill", color: GameColor.ra,
                        text: "为每个已解锁宠物获得记忆碎片以升级它们并解锁新机制。")
            }

        case .laitelaRun:
            let l = state.celestials.laitela
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "arrow.counterclockwise", color: GameColor.laitela,
                        text: "执行现实重置并进入莱特拉的现实。")
                if !l.run.runDescription.isEmpty {
                    InfoRow(icon: "hourglass", color: GameColor.laitela, text: l.run.runDescription)
                }
                if l.run.difficultyTier > 0 {
                    InfoRow(icon: "flame", color: GameColor.laitela,
                            text: "当前失稳层级：\(l.run.difficultyTier)/8 — 可用最大暗物质维度层级：\(l.run.maxAllowedDimension)。")
                    InfoRow(icon: "gift", color: GameColor.laitela,
                            text: "当前奖励：\(l.run.realityReward)（最快完成 \(l.run.fastestCompletionText)）。")
                } else {
                    InfoRow(icon: "star.fill", color: GameColor.laitela,
                            text: "完成现实以使莱特拉失稳，解锁更高的暗物质维度和奖励倍率。")
                }
            }

        case .normalChallenge:
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "exclamationmark.triangle", color: .red,
                        text: "进入挑战将执行一次大坍缩重置，并在特殊限制下开始新的无限。")
                if let info = challengeInfo {
                    InfoRow(icon: "lock.shield", color: .red,
                            text: info.description.prefix(1).uppercased() + info.description.dropFirst())
                }
            }

        case .infinityChallenge:
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "exclamationmark.triangle", color: GameColor.infinity,
                        text: "进入无限挑战将执行带有特殊限制的大坍缩重置。")
                if let info = icInfo {
                    InfoRow(icon: "lock.shield", color: GameColor.infinity,
                            text: info.description.prefix(1).uppercased() + info.description.dropFirst())
                    InfoRow(icon: "target", color: GameColor.infinity,
                            text: "目标：\(info.goal) 反物质")
                    InfoRow(icon: "gift", color: .yellow,
                            text: "奖励：\(info.reward)")
                }
            }

        case .eternityChallenge:
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "exclamationmark.triangle", color: GameColor.eternity,
                        text: "进入永恒挑战将执行带有特殊限制的永恒重置。")
                if let info = ecInfo {
                    InfoRow(icon: "lock.shield", color: GameColor.eternity,
                            text: info.description)
                    InfoRow(icon: "target", color: GameColor.eternity,
                            text: "目标：\(info.goal) IP")
                    InfoRow(icon: "gift", color: .yellow,
                            text: "奖励：\(info.reward)")
                    if info.completions > 0 {
                        InfoRow(icon: "checkmark.circle", color: .green,
                                text: "完成次数：\(info.completions)/\(info.maxCompletions)")
                    }
                }
            }

        case .exitChallenge:
            InfoRow(icon: "arrow.uturn.backward", color: .green,
                    text: "这将让你回到没有任何限制的普通无限。")

        case .enterDilation:
            let dilationGreen = GameColor.dilationGreen
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "arrow.counterclockwise", color: dilationGreen,
                        text: "膨胀时间会开始新的永恒，但所有维度和加速器倍率的指数将降低为 ^0.75。")
                InfoRow(icon: "sparkles", color: dilationGreen,
                        text: "如果你能在膨胀状态下触发永恒，你将根据最高反物质获得超光速粒子。")
            }

        case .exitDilation(let tpGain):
            // Mirror `ExitDilationModal.vue`: under doom, lead with "Dilation is
            // permanent." plus the gain text, dropping the generic "Exiting
            // Dilation will end your current Eternity." flavor line.
            let dilationGreen = GameColor.dilationGreen
            let doomed = engine.pelleDoomed
            VStack(alignment: .leading, spacing: 8) {
                if doomed {
                    if tpGain != "0" {
                        InfoRow(icon: "lock.fill", color: GameColor.pelle,
                                text: "膨胀是永久的。你将获得 \(tpGain) 个超光速粒子并重置当前永恒。")
                    } else {
                        InfoRow(icon: "lock.fill", color: GameColor.pelle,
                                text: "膨胀是永久的。你不会获得任何超光速粒子，并重置当前永恒。")
                    }
                } else {
                    InfoRow(icon: "arrow.uturn.backward", color: dilationGreen,
                            text: "退出膨胀将结束你的当前永恒。")
                    if tpGain != "0" {
                        InfoRow(icon: "star", color: dilationGreen,
                                text: "你将获得 \(tpGain) 个超光速粒子。")
                    } else {
                        InfoRow(icon: "exclamationmark.triangle", color: .secondary,
                                text: "你不会获得任何超光速粒子。")
                    }
                }
            }

        case .awayProgress(let data):
            VStack(alignment: .leading, spacing: 10) {
                Text("你离开了 \(data.elapsedTimeDisplay)：")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ForEach(data.entries) { entry in
                    HStack {
                        Text(entry.label)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(entry.before)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .strikethrough()
                        Image(systemName: "arrow.right")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(entry.after)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.green)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                }
            }

        case .glyphPurge(let harsh, let deleted, let total):
            let explanation = harsh
                ? "严格清除会删除比背包中任何其他符文都严格更差的符文。例如，若一个符文与另一个符文效果完全相同但所有效果数值都更差，它将被删除。"
                : "清除会删除比其他符文严格更差的符文，同时保留足够装备一整套同效果符文的符文。这类似严格清除，但普通清除只有在找到五个更好的符文时才会删除某个符文（而非仅一个）。"
            let verbAction = harsh ? "严格清除" : "清除"
            let verbING = harsh ? "严格清除流程" : "清除流程"
            let extra: String = {
                if deleted == 0 { return "这将不会清除任何符文。" }
                if deleted >= total && total > 0 { return "这将清除你所有的符文。" }
                return "\(verbING)将删除你的 \(deleted)/\(total) 个符文。"
            }()
            VStack(alignment: .leading, spacing: 12) {
                ModalHeadline(text: "你即将 \(verbAction) 你的符文")
                InfoRow(icon: "exclamationmark.triangle", color: .orange,
                        text: "这可能会删除背包中足够好、以后可能想使用的符文。清除将根据你的清除模式来清除符文。确定要这样做吗？")
                InfoRow(icon: "info.circle", color: GameColor.reality, text: explanation)
                InfoRow(icon: "trash", color: GameColor.badPink, text: extra)
            }

        case .deleteAllUnprotectedGlyphs(let deleted, let total):
            let verbLower: String = {
                let g = state.glyphsState
                if g.isRefining { return "精炼" }
                if g.sacrificeUnlocked { return "献祭" }
                return "删除"
            }()
            let extra: String = {
                if deleted == 0 { return "这将不会\(verbLower)任何符文。" }
                if deleted >= total && total > 0 { return "这将\(verbLower)你所有的符文。" }
                return "这将\(verbLower)你的 \(deleted)/\(total) 个符文。"
            }()
            VStack(alignment: .leading, spacing: 12) {
                ModalHeadline(text: "你即将 \(verbLower) 所有未保护的符文")
                InfoRow(icon: "exclamationmark.triangle", color: .orange,
                        text: "确定要 \(verbLower) 背包中所有未保护的符文吗？")
                InfoRow(icon: "trash", color: GameColor.badPink, text: extra)
            }

        case .deleteAllRejectedGlyphs(let deleted, let total):
            let g = state.glyphsState
            let verb = g.isRefining ? "精炼" : "献祭"
            let negativeWarning = g.hasNegativeEffectScore
                ? " 注意：你的部分效果筛选评分为负，可能导致你丢失一些通常想保留的符文。"
                : ""
            let extra: String = {
                if deleted == 0 { return "这将不会移除任何符文。" }
                if deleted >= total && total > 0 { return "这将移除你所有的符文。" }
                return "此过程将移除 \(deleted)/\(total) 个符文。"
            }()
            VStack(alignment: .leading, spacing: 12) {
                ModalHeadline(text: "你即将 \(verb) 所有被拒绝的符文")
                InfoRow(icon: "exclamationmark.triangle", color: .orange,
                        text: "确定要 \(verb) 所有被拒绝的符文吗？这将移除当前符文字符筛选设置会拒绝的所有符文。\(negativeWarning)")
                InfoRow(icon: "trash", color: GameColor.badPink, text: extra)
            }
        }
    }

    // MARK: - Gains

    @ViewBuilder
    private var gains: some View {
        switch modal {
        case .dimensionBoost:
            GainRow(label: "当前提升", value: "\(state.dimBoost.purchasedBoosts)")

        case .galaxy:
            GainRow(label: "当前星系", value: "\(state.galaxy.count)")

        case .bigCrunch:
            VStack(alignment: .leading, spacing: 8) {
                Text("你将获得 \(state.infinity.gainedInfinities) 次无限和 \(state.infinity.gainedIP) 点无限点数。")
                    .font(.subheadline)

                let resources = bigCrunchStartingResources
                if !resources.isEmpty {
                    Text("你将以 \(resources) 开始下一次无限。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

        case .sacrifice:
            VStack(spacing: 8) {
                if let current = state.sacrificeMultiplier {
                    GainRow(label: "当前倍率", value: current)
                }
                if let next = state.sacrificeNextBoost {
                    GainRow(label: "下次提升", value: next)
                }
            }

        case .replicantiGalaxy:
            VStack(spacing: 8) {
                GainRow(label: "当前复制器星系", value: "\(state.replicanti.galaxiesBought)")
            }

        case .eternity:
            EmptyView()

        case .reality:
            let inf = engine.gameState.infinity
            VStack(spacing: 8) {
                if !inf.gainedRM.isEmpty {
                    GainRow(label: "机器", value: inf.gainedRM.replacingOccurrences(of: "获得的机器：", with: ""))
                }
                if !inf.machineStats.isEmpty {
                    GainRow(label: "速率", value: inf.machineStats)
                }
                if !inf.gainedGlyphLevel.isEmpty {
                    GainRow(label: "符文", value: inf.gainedGlyphLevel.replacingOccurrences(of: "符文等级：", with: "等级 "))
                }
                if !inf.realityLevelStats.isEmpty {
                    GainRow(label: "对比最佳", value: inf.realityLevelStats
                        .replacingOccurrences(of: "你将获得一个等级为 ", with: "等级 ")
                        .replacingOccurrences(of: " 的符文（触发现实时），其品质为 ", with: ", "))
                }
                if !inf.realityPPGained.isEmpty {
                    GainRow(label: "特权点", value: inf.realityPPGained)
                }
                if !inf.realityShardsInfo.isEmpty {
                    let lines = inf.realityShardsInfo.components(separatedBy: "\n")
                    GainRow(label: "遗物碎片", value: lines[0])
                    if lines.count > 1 {
                        GainRow(label: "碎片峰值", value: lines[1].replacingOccurrences(of: "峰值：", with: ""))
                    }
                }
                if !inf.realityCelestialInfo.isEmpty {
                    ForEach(inf.realityCelestialInfo.components(separatedBy: "\n").filter { !$0.isEmpty }, id: \.self) { line in
                        GainRow(label: "天神", value: line)
                    }
                }
            }

        case .resetReality:
            EmptyView()

        case .teresaRun:
            EmptyView()

        case .effarigRun:
            EmptyView()

        case .enslavedRun:
            EmptyView()

        case .vRun:
            EmptyView()

        case .raRun:
            EmptyView()

        case .laitelaRun:
            EmptyView()

        case .normalChallenge:
            if let info = challengeInfo {
                VStack(spacing: 8) {
                    GainRow(label: "挑战", value: "挑战\(info.id)")
                    GainRow(label: "奖励", value: info.reward)
                }
            }

        case .infinityChallenge:
            if let info = icInfo {
                VStack(spacing: 8) {
                    GainRow(label: "挑战", value: "无限挑战\(info.id)")
                    GainRow(label: "目标", value: "\(info.goal) 反物质")
                }
            }

        case .eternityChallenge:
            if let info = ecInfo {
                VStack(spacing: 8) {
                    GainRow(label: "挑战", value: "永恒挑战\(info.id)")
                    GainRow(label: "目标", value: "\(info.goal) IP")
                    GainRow(label: "完成次数", value: "\(info.completions)/\(info.maxCompletions)")
                }
            }

        case .exitChallenge:
            EmptyView()

        case .enterDilation:
            EmptyView()

        case .exitDilation:
            EmptyView()

        case .awayProgress:
            EmptyView()

        case .glyphPurge, .deleteAllUnprotectedGlyphs, .deleteAllRejectedGlyphs:
            EmptyView()
        }
    }

    // MARK: - Don't show toggle

    @ViewBuilder
    private var dontShowToggle: some View {
        if case .awayProgress = modal {
            EmptyView()
        } else {
            Toggle("Don't show this again", isOn: $dontShowAgain)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.top, 8)
        }
    }

}

// MARK: - Reusable components

private struct ModalHeadline: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.title3.weight(.semibold))
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct InfoRow: View {
    let icon: String
    let color: Color
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.white)
        }
    }
}

private struct GainRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .monospacedDigit()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
