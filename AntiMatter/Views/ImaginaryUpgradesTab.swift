//
//  ImaginaryUpgradesTab.swift
//  AntiMatter
//
//  Imaginary Upgrades — 25 upgrades in a 5×5 grid.
//  Rows 1-2 (IDs 1-10): rebuyable amplifiers (Autobuyer unlocks at ImaginaryUpgrade(20)).
//  Rows 3-5 (IDs 11-25): single-purchase upgrades with requirements.
//  Visual language matches RealityUpgradesTab (same color palette + card states).
//

import SwiftUI

struct ImaginaryUpgradesTab: View {
    let engine: GameEngine

    @State private var showAlternate = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if engine.pelleDoomed {
                    PelleSimpleDisabledBanner(
                        text: "末日状态下无法使用想象升级（解锁暗物质维度和天神的除外）。"
                    )
                    .padding(.horizontal, 8)
                }
                ImaginaryUpgradesCapHeader(engine: engine)
                ImaginaryUpgradesInfoText(engine: engine)
                ImaginaryUpgradesToggleButton(showAlternate: $showAlternate)
                ImaginaryUpgradesGrid(engine: engine, showAlternate: showAlternate)

                PhoneTabBarSpacer()
            }
            .padding(.vertical, 12)
        }
    }
}

// MARK: - Header

private struct ImaginaryUpgradesCapHeader: View {
    let engine: GameEngine

    var body: some View {
        let imState = engine.gameState.imaginaryUpgrades
        VStack(spacing: 4) {
            Text("你拥有 \(Text(imState.iMAmount).foregroundStyle(GameColor.reality)) 台想象机器。")
                .foregroundStyle(.secondary)
                .font(.subheadline.monospacedDigit())
            Text("你的机器上限为 \(Text(imState.iMCapText).foregroundStyle(GameColor.reality))。")
                .foregroundStyle(.secondary)
                .font(.caption.monospacedDigit())
        }
    }
}

private struct ImaginaryUpgradesInfoText: View {
    let engine: GameEngine

    var body: some View {
        let imState = engine.gameState.imaginaryUpgrades
        VStack(spacing: 6) {
            Text("你已达到现实的极限，无法持有超过 \(imState.capRM) 台现实机器。")
            Text("超过 \(imState.baseRMCap) 获得的机器将提高你可拥有的想象机器上限。")
            Text("想象机器会随时间被动获得，直至上限，但接近上限时获取速度呈指数级减慢。每 \(imState.scaleTimeSeconds) 秒，当前 iM 与上限之间的差距减半。")
            Text("The first two rows can be purchased endlessly; the rest are one-time upgrades with requirements.")
            Text("Long-press an upgrade with a lock icon to prevent failing its unlock condition this Reality.")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 12)
    }
}

private struct ImaginaryUpgradesToggleButton: View {
    @Binding var showAlternate: Bool

    var body: some View {
        Button {
            showAlternate.toggle()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: showAlternate ? "lock.fill" : "eye")
                Text(showAlternate ? "Shift mode: tap to toggle lock" : "Normal mode: tap to purchase")
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(showAlternate ? .yellow : GameColor.reality)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.black)
            .roundedBorder(showAlternate ? .yellow : GameColor.reality, lineWidth: 1)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Grid (compact + regular)

private struct ImaginaryUpgradesGrid: View {
    let engine: GameEngine
    let showAlternate: Bool

    @Environment(\.layoutMetrics) private var metrics

    private static let rowLabels = [
        "第 1 行 — 可重复购买",
        "第 2 行 — 可重复购买",
        "第 3 行",
        "第 4 行",
        "第 5 行"
    ]

    @State private var compactRowWidth: CGFloat = 0

    private static let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)

    var body: some View {
        let upgrades = engine.gameState.imaginaryUpgrades.upgrades

        if metrics.isCompact {
            // 2 cards visible + ~28pt peek, padding 12 each side, spacing 8 between.
            let cardWidth = max(110, (compactRowWidth - 12 - 8 - 28 - 12) / 2)
            VStack(spacing: 16) {
                ForEach(0..<5, id: \.self) { rowIdx in
                    let start = min(rowIdx * 5, upgrades.count)
                    let end = min(start + 5, upgrades.count)
                    let rowUpgrades = Array(upgrades[start..<end])
                    let allBought = rowUpgrades.allSatisfy { $0.isBought || ($0.isRebuyable && $0.boughtAmount > 0) }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text(Self.rowLabels[rowIdx])
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                            if allBought {
                                Text("✓ Complete")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(GameColor.reality)
                            }
                        }
                        .padding(.leading, 12)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(rowUpgrades) { upgrade in
                                    Self.card(engine: engine, upgrade: upgrade, showAlternate: showAlternate)
                                        .frame(width: cardWidth)
                                }
                            }
                            .scrollTargetLayout()
                            .padding(.horizontal, 12)
                        }
                        .scrollTargetBehavior(.viewAligned)
                        .scrollEdgeFade()
                    }
                }
            }
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { newWidth in
                compactRowWidth = newWidth
            }
        } else {
            LazyVGrid(columns: Self.columns, spacing: 8) {
                ForEach(upgrades) { upgrade in
                    Self.card(engine: engine, upgrade: upgrade, showAlternate: showAlternate)
                }
            }
            .padding(.horizontal, 8)
        }
    }

    private static func card(engine: GameEngine, upgrade: ImaginaryUpgradeInfo, showAlternate: Bool) -> ImaginaryUpgradeCard {
        ImaginaryUpgradeCard(
            upgrade: upgrade,
            showAlternate: showAlternate,
            onBuy: { engine.buyImaginaryUpgrade(upgrade.id) },
            onToggleLock: { engine.toggleImaginaryUpgradeLock(upgrade.id) },
            onToggleAutobuyer: { on in engine.toggleImaginaryUpgradeAutobuyer(upgrade.id, on: on) },
            onDebugBuy: { engine.devCommand("ImaginaryUpgrade(\(upgrade.id)).purchase()") },
            onDebugToggle: {
                if upgrade.isRebuyable { return }
                if upgrade.isBought {
                    engine.devCommand("player.reality.imaginaryUpgradeBits &= ~(1 << \(upgrade.id))")
                } else {
                    engine.devCommand("player.reality.imaginaryUpgReqs |= (1 << \(upgrade.id)); player.reality.imaginaryUpgradeBits |= (1 << \(upgrade.id)); EventHub.dispatch(GAME_EVENT.IMAGINARY_UPGRADE_BOUGHT)")
                }
            },
            onDebugUnlock: {
                engine.devCommand("player.reality.imaginaryUpgReqs |= (1 << \(upgrade.id))")
            }
        )
    }
}

// MARK: - Imaginary Upgrade Card

private struct ImaginaryUpgradeCard: View {
    let upgrade: ImaginaryUpgradeInfo
    let showAlternate: Bool
    let onBuy: () -> Void
    let onToggleLock: () -> Void
    let onToggleAutobuyer: (Bool) -> Void
    var onDebugBuy: () -> Void = {}
    var onDebugToggle: () -> Void = {}
    var onDebugUnlock: () -> Void = {}

    private var isBoughtOrCapped: Bool {
        !upgrade.isRebuyable && upgrade.isBought
    }

    private var canInteract: Bool {
        if upgrade.isRebuyable { return upgrade.isAffordable }
        return !upgrade.isBought && upgrade.isAvailable && upgrade.isAffordable
    }

    private var showRequirement: Bool {
        guard !upgrade.isRebuyable else { return false }
        return showAlternate == upgrade.isAvailable
    }

    private var borderColor: Color {
        if upgrade.isPelleDisabled { return GameColor.pelle }
        if isBoughtOrCapped { return GameColor.boughtBorderGreen }
        return GameColor.reality
    }

    private var bgColor: Color {
        // Pelle wins: nullified upgrades show red so they're distinguishable
        // from the regular bought/available/locked states. Mirrors web
        // `c-reality-upgrade-btn--useless`.
        if upgrade.isPelleDisabled { return GameColor.lockedBgRed }
        if isBoughtOrCapped { return GameColor.reality }
        if !upgrade.isAvailable {
            return upgrade.isPossible ? GameColor.possibleBg : GameColor.lockedBgRed
        }
        if upgrade.isAffordable { return .black }
        return GameColor.unavailableBg
    }

    private var textColor: Color {
        if upgrade.isPelleDisabled { return GameColor.pelle.readableOnDark() }
        if isBoughtOrCapped { return .black }
        if !upgrade.isAvailable {
            return upgrade.isPossible ? .black : .white
        }
        return GameColor.reality
    }

    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 3) {
                    Text(upgrade.name)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(textColor)
                        .strikethrough(upgrade.isPelleDisabled)

                    Text(upgrade.description)
                        .font(.caption2)
                        .foregroundStyle(textColor.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .lineLimit(4)
                        .minimumScaleFactor(0.7)
                        .strikethrough(upgrade.isPelleDisabled)

                    if showRequirement {
                        if !upgrade.requirementText.isEmpty {
                            Text("需求：\(upgrade.requirementText)")
                                .font(.caption2)
                                .foregroundStyle(textColor)
                                .multilineTextAlignment(.center)
                                .minimumScaleFactor(0.7)
                                .strikethrough(upgrade.isPelleDisabled)
                        }
                    } else {
                        if !upgrade.effectText.isEmpty {
                            Text("当前：\(upgrade.effectText)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(isBoughtOrCapped ? .black.opacity(0.7) : textColor.opacity(0.75))
                                .strikethrough(upgrade.isPelleDisabled)
                        }
                        if !isBoughtOrCapped {
                            Text("花费：\(upgrade.cost) 想象机器")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(textColor.opacity(0.7))
                            if !upgrade.etaText.isEmpty {
                                Text(upgrade.etaText)
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(textColor.opacity(0.6))
                            }
                        }
                    }

                    if upgrade.isRebuyable && upgrade.boughtAmount > 0 {
                        Text("已购买：\(upgrade.boughtAmount)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(textColor.opacity(0.75))
                            .strikethrough(upgrade.isPelleDisabled)
                    }
                }
                .frame(maxWidth: .infinity)

                if upgrade.canLock || upgrade.hasLock {
                    Image(systemName: upgrade.hasLock ? "lock.fill" : "lock.open")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(upgrade.hasLock ? .yellow : .white.opacity(0.6))
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color.black.opacity(0.75)))
                        .offset(x: 8, y: -8)
                }
            }
            .padding(6)
            .frame(maxWidth: .infinity, minHeight: 110)
            .background(bgColor)
            .roundedBorder(borderColor, lineWidth: 1.5)
            .contentShape(Rectangle())
            .onTapGesture {
                // In shift mode, tap toggles lock (if lockable); otherwise buy.
                if showAlternate, upgrade.canLock || upgrade.hasLock {
                    onToggleLock()
                } else if canInteract {
                    onBuy()
                }
            }
            #if DEBUG
            .contextMenu {
                if upgrade.isRebuyable {
                    Button { onDebugBuy() } label: { Label("购买 +1", systemImage: "plus.circle") }
                } else if upgrade.isBought {
                    Button(role: .destructive) { onDebugToggle() } label: {
                        Label("取消购买升级", systemImage: "xmark.circle")
                    }
                } else {
                    Button { onDebugToggle() } label: {
                        Label("强制购买", systemImage: "checkmark.circle")
                    }
                    if !upgrade.isAvailable {
                        Button { onDebugUnlock() } label: {
                            Label("解锁条件", systemImage: "lock.open")
                        }
                    }
                }
            }
            #endif

            if upgrade.isRebuyable && upgrade.autobuyerAvailable {
                Toggle(isOn: Binding(
                    get: { upgrade.isAutobuyerOn },
                    set: { onToggleAutobuyer($0) }
                )) {
                    Text("Auto")
                        .font(.caption2)
                        .foregroundStyle(GameColor.reality)
                }
                .toggleStyle(.switch)
                .labelsHidden()
                .scaleEffect(0.7)
                .frame(height: 20)
            }
        }
    }
}
