//
//  KeyboardShortcuts.swift
//  AntiMatter
//
//  Source of truth for hardware-keyboard support: the binding table consumed
//  by `KeyCommandHost` (for `UIKeyCommand` registration) and by
//  `KeyboardShortcutsSheet` (for the Options-tab listing).
//
//  Conventions mirror web `src/core/hotkeys.js`:
//    - Bare letters / digits for primary actions.
//    - `shift+` for single-buy / toggle variants.
//    - `alt+` (Option) for autobuyer toggles.
//    - `shift+alt+` for autobuyer buy-singles toggles.
//    - `mod+` (Cmd on Mac/iPad) for save / export / sheet utilities.
//
//  Bindings are always registered. Visibility predicates only gate the
//  Options sheet display — pressing a hidden binding still works.
//
//  Out of scope for v1 (documented):
//    - `f`, `9`, `shift+d`, `shift+g`, `cmd+opt+a`, `F10`, electron-zoom
//    - Modifier-state UI relabel (no shift-held button label flipping)
//    - `cmd+z` / `cmd+y` Automator script-revision undo (UITextView native
//      undo wins; reintroduce if/when a revision-history affordance ships)
//

import UIKit

// MARK: - Shortcut category

enum KeyboardShortcutCategory: String, CaseIterable, Hashable {
    case buying     = "购买"
    case prestige   = "转生"
    case autobuyers = "自动购买器"
    case navigation = "导航"
    case ui         = "界面"

    /// Display order in the Options sheet.
    var sortIndex: Int {
        switch self {
        case .buying:     0
        case .prestige:   1
        case .autobuyers: 2
        case .navigation: 3
        case .ui:         4
        }
    }
}

// MARK: - Visibility predicate

/// Visibility predicates resolve against a small dictionary of named flags
/// (populated by `GameEngine.loadKeyboardShortcutVisibility`). Keeping the
/// predicate symbolic — rather than a closure — means we don't capture
/// engine references at module-init time.
enum KeyboardShortcutVisibility {
    case always
    case flag(String)
    /// Logical OR of multiple flags. Empty list ⇒ never visible.
    case anyFlag([String])

    func evaluate(_ flags: [String: Bool]) -> Bool {
        switch self {
        case .always: return true
        case .flag(let key): return flags[key] ?? false
        case .anyFlag(let keys): return keys.contains { flags[$0] ?? false }
        }
    }
}

// MARK: - Shortcut descriptor

/// One row of the binding table. Drives both `UIKeyCommand` construction
/// and the Options-tab listing.
struct KeyboardShortcutDescriptor: Identifiable {
    /// Stable identifier (used by ForEach + SwiftUI diffing).
    let id: String

    /// User-facing name. Localizable at the call site.
    let name: String

    /// Display order group.
    let category: KeyboardShortcutCategory

    /// The actual key character or named input. For arrows / esc, use a
    /// `UIKeyCommand.input*` constant; for everything else, the literal
    /// character we want UIKit to match against the keystroke's generated
    /// output (case-insensitive — UIKit lowercases for matching).
    let input: String

    /// Modifier flags. Empty for bare letters.
    let modifiers: UIKeyModifierFlags

    /// Whether to show this binding in the Options sheet.
    let visibility: KeyboardShortcutVisibility

    /// Engine action invoked on keystroke. Closure receives the engine + the
    /// sidebar state (when present) so navigation/dismiss actions can route
    /// without grabbing references at descriptor-build time.
    let action: KeyboardShortcutAction
}

/// Action closures are split by what context they need so we can keep them
/// simple at the call site. All run on main.
enum KeyboardShortcutAction {
    case engine((GameEngine) -> Void)
    case engineSidebar((GameEngine, SidebarState?) -> Void)
}

// MARK: - The table

enum KeyboardShortcuts {

    /// Full binding table. Build once at module-init and reuse — the
    /// closures don't capture per-call state.
    static let all: [KeyboardShortcutDescriptor] = buildTable()

    private static func buildTable() -> [KeyboardShortcutDescriptor] {
        var rows: [KeyboardShortcutDescriptor] = []

        // MARK: - Buying

        // 1-8 → buy max dimension; shift+1-8 → buy one.
        for tier in 1...8 {
            rows.append(.init(
                id: "buyMaxDim\(tier)",
                name: "最大化 \(Self.dimensionName(tier))",
                category: .buying,
                input: "\(tier)",
                modifiers: [],
                visibility: .always,
                action: .engine { $0.buyMaxDimension(tier) }
            ))
            rows.append(.init(
                id: "buyOneDim\(tier)",
                name: "购买一个 \(Self.dimensionName(tier))",
                category: .buying,
                input: "\(tier)",
                modifiers: .shift,
                visibility: .always,
                action: .engine { $0.buyDimension(tier) }
            ))
        }

        rows.append(.init(
            id: "buyMaxTickspeed",
            name: "最大化加速器",
            category: .buying,
            input: "t",
            modifiers: [],
            visibility: .flag("tickspeedUnlocked"),
            action: .engine { $0.buyMaxTickSpeed() }
        ))
        rows.append(.init(
            id: "buyOneTickspeed",
            name: "购买一次加速器",
            category: .buying,
            input: "t",
            modifiers: .shift,
            visibility: .flag("tickspeedUnlocked"),
            action: .engine { $0.buyTickSpeed() }
        ))

        rows.append(.init(
            id: "maxAll",
            name: "全部最大化",
            category: .buying,
            input: "m",
            modifiers: [],
            visibility: .always,
            action: .engine { $0.maxAll() }
        ))

        rows.append(.init(
            id: "sacrifice",
            name: "维度献祭",
            category: .buying,
            input: "s",
            modifiers: [],
            visibility: .flag("sacrificeUnlocked"),
            action: .engine { $0.sacrifice() }
        ))

        rows.append(.init(
            id: "dimBoost",
            name: "维度提升",
            category: .buying,
            input: "d",
            modifiers: [],
            visibility: .flag("dimBoostUnlocked"),
            action: .engine { $0.buyDimensionBoost() }
        ))

        rows.append(.init(
            id: "galaxy",
            name: "反物质星系",
            category: .buying,
            input: "g",
            modifiers: [],
            visibility: .flag("galaxyUnlocked"),
            action: .engine { $0.buyGalaxy() }
        ))

        // MARK: - Prestige

        rows.append(.init(
            id: "bigCrunch",
            name: "大坍缩",
            category: .prestige,
            input: "c",
            modifiers: [],
            visibility: .anyFlag(["infinityUnlocked", "canCrunch"]),
            action: .engine { $0.bigCrunch() }
        ))

        rows.append(.init(
            id: "replicantiGalaxy",
            name: "复制器星系",
            category: .prestige,
            input: "r",
            modifiers: [],
            visibility: .anyFlag(["replicantiUnlocked", "eternityUnlocked"]),
            action: .engine { $0.replicantiGalaxy() }
        ))

        rows.append(.init(
            id: "eternity",
            name: "永恒",
            category: .prestige,
            input: "e",
            modifiers: [],
            visibility: .anyFlag(["eternityUnlocked", "canEternity"]),
            action: .engine { $0.requestEternity() }
        ))

        rows.append(.init(
            id: "toggleTSRespec",
            name: "切换时间研究洗点",
            category: .prestige,
            input: "e",
            modifiers: .shift,
            visibility: .flag("eternityUnlocked"),
            action: .engine { $0.toggleTSRespec() }
        ))

        rows.append(.init(
            id: "dilation",
            name: "进入/退出膨胀",
            category: .prestige,
            input: "l",
            modifiers: [],
            visibility: .anyFlag(["dilationUnlocked", "realityUnlocked"]),
            action: .engine { $0.requestDilation() }
        ))

        rows.append(.init(
            id: "reality",
            name: "现实",
            category: .prestige,
            input: "y",
            modifiers: [],
            visibility: .anyFlag(["realityUnlocked", "canReality"]),
            action: .engine { $0.requestReality() }
        ))

        rows.append(.init(
            id: "toggleGlyphRespec",
            name: "切换符文卸下",
            category: .prestige,
            input: "y",
            modifiers: .shift,
            visibility: .flag("realityUnlocked"),
            action: .engine { $0.toggleGlyphRespec() }
        ))

        rows.append(.init(
            id: "armageddon",
            name: "末日决战",
            category: .prestige,
            input: "z",
            modifiers: [],
            visibility: .flag("pelleDoomed"),
            action: .engine { $0.armageddonRequest() }
        ))

        rows.append(.init(
            id: "togglePelleGlyphRespec",
            name: "切换符文卸下（佩勒）",
            category: .prestige,
            input: "z",
            modifiers: .shift,
            visibility: .flag("pelleDoomed"),
            action: .engine { $0.togglePelleGlyphRespec() }
        ))

        // MARK: - Autobuyers

        rows.append(.init(
            id: "toggleAllAutobuyers",
            name: "暂停/继续自动购买器",
            category: .autobuyers,
            input: "a",
            modifiers: [],
            visibility: .flag("autobuyersUnlocked"),
            action: .engine { $0.toggleAllAutobuyers() }
        ))

        // alt+letter / shift+alt+letter — toggle / buy-singles for named autobuyers.
        let namedAutobuyers: [(input: String, type: String, label: String)] = [
            ("t", "tickspeed",        "加速器"),
            ("s", "sacrifice",        "献祭"),
            ("d", "dimboost",         "维度提升"),
            ("g", "galaxy",           "反物质星系"),
            ("r", "replicantiGalaxy", "复制器星系"),
            ("c", "bigCrunch",        "大坍缩"),
            ("e", "eternity",         "永恒"),
            ("y", "reality",          "现实"),
        ]
        for ab in namedAutobuyers {
            let type = ab.type
            rows.append(.init(
                id: "toggleAB-\(type)",
                name: "切换 \(ab.label) 自动购买器",
                category: .autobuyers,
                input: ab.input,
                modifiers: .alternate,
                visibility: .flag("autobuyersUnlocked"),
                action: .engine { $0.toggleAutobuyer(type) }
            ))
            // Only Tickspeed exposes a buy-singles toggle in web `hotkeys.js`.
            if type == "tickspeed" {
                rows.append(.init(
                    id: "toggleABMode-\(type)",
                    name: "切换加速器单次购买",
                    category: .autobuyers,
                    input: ab.input,
                    modifiers: [.shift, .alternate],
                    visibility: .flag("autobuyersUnlocked"),
                    action: .engine { $0.toggleAutobuyerMode(type) }
                ))
            }
        }

        // alt+1-8 / shift+alt+1-8 — AD autobuyer toggles + buy-singles.
        for tier in 1...8 {
            rows.append(.init(
                id: "toggleABAntimatter\(tier)",
                name: "切换 \(Self.dimensionName(tier)) 自动购买器",
                category: .autobuyers,
                input: "\(tier)",
                modifiers: .alternate,
                visibility: .flag("autobuyersUnlocked"),
                action: .engine { $0.toggleAutobuyer("antimatterDimension", tier: tier) }
            ))
            rows.append(.init(
                id: "toggleABModeAntimatter\(tier)",
                name: "切换 \(Self.dimensionName(tier)) 单次购买",
                category: .autobuyers,
                input: "\(tier)",
                modifiers: [.shift, .alternate],
                visibility: .flag("autobuyersUnlocked"),
                action: .engine { $0.toggleAutobuyerMode("antimatterDimension", tier: tier) }
            ))
        }

        rows.append(.init(
            id: "toggleContinuum",
            name: "切换连续统",
            category: .autobuyers,
            input: "a",
            modifiers: .alternate,
            visibility: .flag("laitelaContinuumUnlocked"),
            action: .engine { $0.toggleContinuum() }
        ))

        // MARK: - Navigation

        rows.append(.init(
            id: "subtabPrev",
            name: "上一个子标签",
            category: .navigation,
            input: "[",
            modifiers: .command,
            visibility: .always,
            action: .engineSidebar { engine, sidebar in
                sidebar?.cycleSubtab(direction: -1, engine: engine)
            }
        ))
        rows.append(.init(
            id: "subtabNext",
            name: "下一个子标签",
            category: .navigation,
            input: "]",
            modifiers: .command,
            visibility: .always,
            action: .engineSidebar { engine, sidebar in
                sidebar?.cycleSubtab(direction: +1, engine: engine)
            }
        ))

        // MARK: - UI

        rows.append(.init(
            id: "automatorToggle",
            name: "开始/暂停自动化器",
            category: .ui,
            input: "u",
            modifiers: [],
            visibility: .flag("automatorUnlocked"),
            action: .engine { $0.automatorToggleRunning() }
        ))
        rows.append(.init(
            id: "automatorRestart",
            name: "重启自动化器",
            category: .ui,
            input: "u",
            modifiers: .shift,
            visibility: .flag("automatorUnlocked"),
            action: .engine { $0.automatorRestart() }
        ))

        rows.append(.init(
            id: "toggleBlackHole",
            name: "切换黑洞",
            category: .ui,
            input: "b",
            modifiers: [],
            visibility: .flag("blackHolesUnlocked"),
            action: .engine { $0.toggleBlackHolePause() }
        ))

        rows.append(.init(
            id: "save",
            name: "保存游戏",
            category: .ui,
            input: "s",
            modifiers: .command,
            visibility: .always,
            action: .engine { engine in
                engine.save()
                engine.enqueueToast(type: "info", text: "游戏已保存")
            }
        ))
        rows.append(.init(
            id: "export",
            name: "导出存档",
            category: .ui,
            input: "e",
            modifiers: .command,
            visibility: .always,
            action: .engine { $0.exportSave() }
        ))

        rows.append(.init(
            id: "dismissEsc",
            name: "关闭面板",
            category: .ui,
            input: UIKeyCommand.inputEscape,
            modifiers: [],
            visibility: .always,
            action: .engineSidebar { engine, _ in
                Task { @MainActor in engine.dismissTopGameSheet() }
            }
        ))
        // `⌘.` alias for Esc — common iPadOS convention. Not shown in the
        // Options sheet to keep the list clean (Esc is the canonical hint).
        rows.append(.init(
            id: "dismissCmdPeriod",
            name: "关闭面板（Cmd-句点）",
            category: .ui,
            input: ".",
            modifiers: .command,
            visibility: .anyFlag([]),   // never visible — alias only
            action: .engineSidebar { engine, _ in
                Task { @MainActor in engine.dismissTopGameSheet() }
            }
        ))

        // MARK: - Secret-achievement keyboard bindings (web `hotkeys.js`).
        //
        // All hidden from the Options sheet — they're easter eggs the
        // player should discover by experimentation, not have spoiled.
        // Each fires its action directly; the Konami sequence (SA #17)
        // is tracked by `KonamiTracker` intercepting in `KeyCommandHost`.

        // F → SecretAchievement(13) "It pays to have respect"
        rows.append(.init(
            id: "payRespects",
            name: "致敬",
            category: .ui,
            input: "f",
            modifiers: [],
            visibility: .anyFlag([]),
            action: .engine { $0.payRespects() }
        ))

        // 9 → SecretAchievement(41) "That dimension doesn't exist"
        // Keyboard parity with web `hotkeys.js:294-300` + the iOS tap-zone
        // hook in DimensionsTab. Both surfaces fire the same unlock.
        rows.append(.init(
            id: "tryBuyDim9",
            name: "不存在",
            category: .ui,
            input: "9",
            modifiers: [],
            visibility: .anyFlag([]),
            action: .engine { $0.tryPurchaseNinthDimension() }
        ))

        // Arrow keys + Enter → no-op actions registered so UIKit routes
        // the keystrokes to `KeyCommandHost.handleKeyCommand`, where
        // `KonamiTracker` records them. No-op is intentional — these keys
        // have no other game purpose on iOS.
        let konamiOnlyKeys: [(id: String, input: String)] = [
            ("konamiUp",    UIKeyCommand.inputUpArrow),
            ("konamiDown",  UIKeyCommand.inputDownArrow),
            ("konamiLeft",  UIKeyCommand.inputLeftArrow),
            ("konamiRight", UIKeyCommand.inputRightArrow),
            ("konamiEnter", "\r"),
        ]
        for entry in konamiOnlyKeys {
            rows.append(.init(
                id: entry.id,
                name: "科乐美秘技追踪器",
                category: .ui,
                input: entry.input,
                modifiers: [],
                visibility: .anyFlag([]),
                action: .engine { _ in /* tracked at host */ }
            ))
        }

        return rows
    }

    /// Filter to the rows that should appear in the Options sheet for the
    /// current visibility flag snapshot.
    static func visibleRows(for flags: [String: Bool]) -> [KeyboardShortcutDescriptor] {
        all.filter { $0.visibility.evaluate(flags) }
    }

    // MARK: - Helpers

    private static func dimensionName(_ tier: Int) -> String {
        let names = ["第一", "第二", "第三", "第四", "第五", "第六", "第七", "第八"]
        let suffix = "反物质维度"
        guard tier >= 1 && tier <= 8 else { return suffix }
        return "\(names[tier - 1])\(suffix)"
    }
}

// MARK: - Display formatting

extension KeyboardShortcutDescriptor {
    /// Compact key-cap rendering: `⇧⌥1`, `⌘S`, `Esc`, `[`, etc. Used by the
    /// Options sheet and `UIKeyCommand.discoverabilityTitle`.
    var displayCombo: String {
        var parts: [String] = []
        if modifiers.contains(.control) { parts.append("⌃") }
        if modifiers.contains(.alternate) { parts.append("⌥") }
        if modifiers.contains(.shift) { parts.append("⇧") }
        if modifiers.contains(.command) { parts.append("⌘") }
        parts.append(Self.displayKey(for: input))
        return parts.joined()
    }

    private static func displayKey(for input: String) -> String {
        switch input {
        case UIKeyCommand.inputEscape: return "Esc"
        case UIKeyCommand.inputUpArrow: return "↑"
        case UIKeyCommand.inputDownArrow: return "↓"
        case UIKeyCommand.inputLeftArrow: return "←"
        case UIKeyCommand.inputRightArrow: return "→"
        default: return input.uppercased()
        }
    }
}
