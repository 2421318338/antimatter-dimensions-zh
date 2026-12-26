//
//  TimeDilationTab.swift
//  AntiMatter
//
//  Time Dilation — late-eternity mechanic with Tachyon Particles,
//  Dilated Time, Tachyon Galaxies, and dilation upgrades.
//

import SwiftUI

struct TimeDilationTab: View {
    let engine: GameEngine
    @Environment(\.layoutMetrics) private var metrics

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if engine.pelleDoomed {
                    PelleSimpleDisabledBanner(
                        text: "末日前的膨胀时间和超光速粒子倍率已被禁用。只有 ×2 可购买升级仍然生效。"
                    )
                }
                TimeDilationHeaderSection(engine: engine)
                TimeDilationButton(engine: engine)
                TimeDilationCurrencySection(engine: engine)
                TimeDilationGalaxySection(engine: engine)
                TimeDilationUpgradesSection(engine: engine)
                PhoneTabBarSpacer()
            }
            .padding(.vertical, 16)
            .padding(.horizontal, metrics.contentHPadding)
        }
    }
}

// MARK: - Header

private struct TimeDilationHeaderSection: View {
    let engine: GameEngine

    var body: some View {
        let dilation = engine.gameState.eternity.dilation
        VStack(spacing: 6) {
            Text("Time Dilation")
                .font(.title3.weight(.medium))

            Text("你拥有 \(Text(dilation.tachyonParticles).foregroundStyle(GameColor.dilationGreen)) 个超光速粒子。")
                .foregroundStyle(.secondary)
                .font(.subheadline.monospacedDigit())
        }
    }
}

// MARK: - Dilation button

private struct TimeDilationButton: View {
    let engine: GameEngine

    var body: some View {
        let dilation = engine.gameState.eternity.dilation
        // Mirror `DilationButton.vue`:
        //   - Doomed + active     → "Dilation is permanent." (no longer "Disable Dilation.")
        //   - Doomed + inactive + !canDilateInPelle → "Dilate time. Requires X Remnants" (button is a no-op)
        //   - Otherwise           → original behavior.
        let doomed = engine.pelleDoomed
        let primaryLabel: String = {
            if dilation.isActive {
                return doomed ? "膨胀是永久的。" : "禁用膨胀。"
            }
            return "膨胀时间。"
        }()
        let showRemnantRequirement = doomed && !dilation.isActive && !dilation.pelleCanDilate
        // The button's tap is a no-op when doomed and below the remnant
        // requirement; matches `startDilatedEternityRequest()`'s early-return.
        let canTapWhenInactive = !doomed || dilation.pelleCanDilate
        GameButton(
            borderColor: GameColor.dilationGreen,
            isEnabled: true
        ) {
            if !dilation.isActive && !canTapWhenInactive { return }
            engine.requestDilation()
        } label: {
            VStack(spacing: 4) {
                Text(primaryLabel)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(GameColor.dilationGreen)

                if showRemnantRequirement {
                    Text("需要 \(dilation.pelleRemnantRequirement) 残余")
                        .font(.caption)
                        .foregroundStyle(GameColor.dilationGreen)
                } else {
                    Group {
                        if dilation.canEternity && dilation.hasGain {
                            Text("获得 \(dilation.tachyonGain) 个超光速粒子。")
                        } else if dilation.hasGain {
                            Text("达到 \(dilation.eternityGoal) 无限点数以触发永恒并获得超光速粒子。")
                        } else {
                            Text("达到 \(dilation.requiredForGain) 反物质以获得更多超光速粒子。")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(GameColor.dilationGreen)
                    .opacity(dilation.isActive ? 1 : 0)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .frame(minHeight: 60)
        }
    }
}

// MARK: - Currency display

private struct TimeDilationCurrencySection: View {
    let engine: GameEngine

    var body: some View {
        let dilation = engine.gameState.eternity.dilation
        VStack(spacing: 4) {
            Text("你拥有 \(Text(dilation.dilatedTime).foregroundStyle(GameColor.eternity)) 膨胀时间。\(Text("+\(dilation.dilatedTimePerSec)/秒").foregroundStyle(GameColor.eternity))")
                .foregroundStyle(.secondary)
                .font(.subheadline.monospacedDigit())
        }
    }
}

// MARK: - Galaxy display

private struct TimeDilationGalaxySection: View {
    let engine: GameEngine

    var body: some View {
        let dilation = engine.gameState.eternity.dilation
        VStack(spacing: 4) {
            Text("下一个超光速星系在 \(Text(dilation.nextGalaxyThreshold).foregroundStyle(GameColor.eternity)) 膨胀时间")
                .foregroundStyle(.secondary)
                .font(.caption.monospacedDigit())

            Text("超光速星系总数：\(dilation.tachyonGalaxies)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)

            if !dilation.galaxyTimeEstimate.isEmpty {
                Text("预计：\(dilation.galaxyTimeEstimate)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Upgrades

private struct TimeDilationUpgradesSection: View {
    let engine: GameEngine

    private static let upgradeColumns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
    ]

    var body: some View {
        let dilation = engine.gameState.eternity.dilation
        let rebuyableUpgrades = dilation.upgrades.filter { $0.isRebuyable && !$0.pelleOnly }
        let singleUpgrades = dilation.upgrades.filter { !$0.isRebuyable && !$0.pelleOnly }
        let pelleRebuyables = dilation.upgrades.filter { $0.isRebuyable && $0.pelleOnly }
        let pelleSingles = dilation.upgrades.filter { !$0.isRebuyable && $0.pelleOnly }

        VStack(spacing: 12) {
            DilationRebuyableRow(engine: engine, items: rebuyableUpgrades)

            // Pelle-only rebuyables (paradox milestone)
            if !pelleRebuyables.isEmpty {
                DilationRebuyableRow(engine: engine, items: pelleRebuyables)
            }

            // Single-purchase upgrades (grid)
            LazyVGrid(columns: Self.upgradeColumns, spacing: 8) {
                ForEach(singleUpgrades) { upgrade in
                    DilationUpgradeCard(upgrade: upgrade, isPelleDoomed: engine.pelleDoomed) {
                        engine.buyDilationUpgrade(upgrade.id)
                    }
                }
            }

            // Pelle-only single-purchase upgrades (paradox milestone)
            if !pelleSingles.isEmpty {
                LazyVGrid(columns: Self.upgradeColumns, spacing: 8) {
                    ForEach(pelleSingles) { upgrade in
                        DilationUpgradeCard(upgrade: upgrade, isPelleDoomed: engine.pelleDoomed) {
                            engine.buyDilationUpgrade(upgrade.id)
                        }
                    }
                }
            }
        }
    }
}

private struct DilationRebuyableRow: View {
    let engine: GameEngine
    let items: [DilationUpgradeInfo]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(items) { upgrade in
                VStack(spacing: 4) {
                    DilationUpgradeCard(upgrade: upgrade, isPelleDoomed: engine.pelleDoomed) {
                        engine.buyDilationUpgrade(upgrade.id)
                    }
                    // Auto toggle is gated on `Autobuyer.dilationUpgrade.isUnlocked`
                    // which already returns `false` under doom (per
                    // `dilation-upgrade-autobuyer.js` `isUnlocked` getter).
                    if upgrade.isAutoUnlocked {
                        Toggle(isOn: Binding(
                            get: { upgrade.isAutoActive },
                            set: { _ in engine.toggleDilationUpgradeAutobuyer(upgrade.id) }
                        )) {
                            Text("Auto:")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(GameColor.dilationGreen)
                        }
                        .toggleStyle(.switch)
                        .tint(GameColor.dilationGreen)
                    }
                }
            }
        }
    }
}

// MARK: - Dilation Upgrade Card

private struct DilationUpgradeCard: View {
    let upgrade: DilationUpgradeInfo
    var isPelleDoomed: Bool = false
    let onBuy: () -> Void

    private let dilationGreen = GameColor.dilationGreen
    private let dilationBorder = GameColor.dilationBorder
    private let unavailableBg = GameColor.dilationDisabledBg

    private var isComplete: Bool { upgrade.isBought || upgrade.isCapped }

    /// Web `DilationUpgradeButton.vue.isUseless` — ids 3 (`tachyonGain`) and
    /// 7 (`ipMultDT`) are permanently disabled in Doomed Reality. Web applies
    /// `o-pelle-disabled-pointer` (cursor not-allowed + pointer-events: none)
    /// + `o-pelle-disabled` (strikethrough) + `o-dilation-upgrade--useless`
    /// (Pelle-red bg). Replicate all three on iOS.
    private var isPelleUseless: Bool {
        isPelleDoomed && (upgrade.id == 3 || upgrade.id == 7)
    }

    private var borderColor: Color {
        if isPelleUseless { return .black }
        if isComplete { return .black }
        return dilationBorder
    }

    private var bgColor: Color {
        if isPelleUseless { return GameColor.lockedBgRed }
        if isComplete { return dilationGreen }
        if upgrade.isAffordable { return .black }
        return unavailableBg
    }

    private var textColor: Color {
        if isPelleUseless { return .black }
        if isComplete { return .black }
        if upgrade.isAffordable { return dilationGreen }
        return Color(white: 0.35)
    }

    var body: some View {
        Button {
            Haptics.tap()
            onBuy()
        } label: {
            VStack(spacing: 4) {
                Text(upgrade.description)
                    .font(.caption2)
                    .foregroundStyle(textColor)
                    .multilineTextAlignment(.center)
                    .lineLimit(7)
                    .minimumScaleFactor(0.65)
                    .strikethrough(isPelleUseless)

                if !upgrade.effectText.isEmpty {
                    Text(upgrade.effectText)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(isPelleUseless ? .black : (isComplete ? .black : dilationGreen))
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .strikethrough(isPelleUseless)
                }

                if upgrade.isRebuyable && upgrade.boughtAmount > 0 {
                    Text("已购买：\(upgrade.boughtAmount)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(isComplete ? .black : .secondary)
                }

                if upgrade.isCapped {
                    Text("Capped")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.black)
                } else if !upgrade.isBought && !isPelleUseless {
                    Text("花费：\(upgrade.cost) DT")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            .padding(4)
            // Bumped from 120/100 — long descriptions like "Time Dimensions are
            // affected by Replicanti multiplier ^0.10, reduced effect above
            // 1e9000" + the effect line + cost truncated at 100pt.
            .frame(maxWidth: .infinity, minHeight: upgrade.isRebuyable ? 145 : 130, maxHeight: upgrade.isRebuyable ? 145 : 130)
            .background(bgColor)
            .roundedBorder(borderColor, lineWidth: 1.5)
        }
        .buttonStyle(.plain)
        .allowsHitTesting(
            !isPelleUseless &&
            (upgrade.isRebuyable ? (upgrade.isAffordable && !upgrade.isCapped) : (!upgrade.isBought && upgrade.isAffordable))
        )
    }
}
