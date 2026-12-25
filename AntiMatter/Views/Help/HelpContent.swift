//
//  HelpContent.swift
//  AntiMatter
//
//  Catalogue of help sections surfaced in Options → Help.
//
//  Each `HelpSection` knows its display title, the markdown file it loads
//  from `Resources/HelpContent/<filename>.md`, a visibility predicate gated
//  on progression (so a fresh save doesn't see "Pelle Strikes"), and the
//  progression flag set passed to `MarkdownLoader` for within-section
//  `[if:flag]` reveals (used by Common Abbreviations).
//
//  Section ordering matches web's progression order so the index reads
//  naturally. Visibility predicates use `engine.*Unlocked` flags polled
//  every tick in `pollDirect()`.
//

import Foundation

struct HelpSection: Identifiable {
    let id: String           // stable id used by search/state
    let title: String        // display title
    let filename: String     // stem under Resources/HelpContent/
    let isVisible: (GameEngine) -> Bool

    /// Optional within-section progression flags. Used by Common Abbreviations
    /// to reveal abbreviation rows progressively. Empty by default — most
    /// sections have static bodies and rely on `isVisible` alone.
    let progressionFlags: (GameEngine) -> Set<String>

    init(
        id: String,
        title: String,
        filename: String,
        isVisible: @escaping (GameEngine) -> Bool = { _ in true },
        progressionFlags: @escaping (GameEngine) -> Set<String> = { _ in [] }
    ) {
        self.id = id
        self.title = title
        self.filename = filename
        self.isVisible = isVisible
        self.progressionFlags = progressionFlags
    }
}

enum HelpContent {
    /// Progression flag names used by `[if:flag]` line-prefix conditionals
    /// inside section markdown. Defined in one place so the markdown files
    /// and the engine reads can't drift.
    enum Flag {
        static let infinity = "infinity"
        static let replicanti = "replicanti"
        static let eternity = "eternity"
        static let dilation = "dilation"
        static let reality = "reality"
        static let effarig = "effarig"
        static let laitela = "laitela"
    }

    /// Collect every progression flag that's currently active for `engine`.
    /// Used as the default flag set for sections that don't override
    /// `progressionFlags`.
    static func defaultFlags(for engine: GameEngine) -> Set<String> {
        var flags: Set<String> = []
        if engine.infinityUnlocked { flags.insert(Flag.infinity) }
        if engine.replicantiUnlocked { flags.insert(Flag.replicanti) }
        if engine.eternityUnlocked { flags.insert(Flag.eternity) }
        if engine.dilationUnlocked { flags.insert(Flag.dilation) }
        if engine.realityUnlocked { flags.insert(Flag.reality) }
        if engine.effarigEternityUnlocked { flags.insert(Flag.effarig) }
        if engine.laitelaUnlocked { flags.insert(Flag.laitela) }
        return flags
    }

    /// All help sections, ordered by web's progression order.
    static let sections: [HelpSection] = [
        // MARK: Always-visible — meta + early game

        HelpSection(
            id: "your-savefile",
            title: "你的存档",
            filename: "your-savefile"
        ),
        HelpSection(
            id: "customization",
            title: "个性化设置",
            filename: "customization"
        ),
        HelpSection(
            id: "offline-progress",
            title: "离线进度",
            filename: "offline-progress"
        ),
        HelpSection(
            id: "effect-stacking",
            title: "效果叠加",
            filename: "effect-stacking"
        ),
        HelpSection(
            id: "common-abbreviations",
            title: "常用缩写",
            filename: "common-abbreviations",
            isVisible: { $0.infinityUnlocked },
            progressionFlags: { Self.defaultFlags(for: $0) }
        ),
        HelpSection(
            id: "antimatter-dimensions",
            title: "反物质维度",
            filename: "antimatter-dimensions"
        ),
        HelpSection(
            id: "tickspeed",
            title: "计数频率",
            filename: "tickspeed"
        ),
        HelpSection(
            id: "dimension-boosts",
            title: "维度提升",
            filename: "dimension-boosts"
        ),
        HelpSection(
            id: "antimatter-galaxies",
            title: "反物质星系",
            filename: "antimatter-galaxies"
        ),
        HelpSection(
            id: "dimensional-sacrifice",
            title: "维度献祭",
            filename: "dimensional-sacrifice"
        ),
        HelpSection(
            id: "achievements",
            title: "成就",
            filename: "achievements"
        ),

        // MARK: Infinity tier

        HelpSection(
            id: "infinity",
            title: "无限",
            filename: "infinity",
            isVisible: { $0.infinityUnlocked }
        ),
        HelpSection(
            id: "normal-challenges",
            title: "普通挑战",
            filename: "normal-challenges",
            isVisible: { $0.infinityUnlocked }
        ),
        HelpSection(
            id: "autobuyers",
            title: "自动购买器",
            filename: "autobuyers",
            isVisible: { $0.infinityUnlocked }
        ),
        HelpSection(
            id: "break-infinity",
            title: "打破无限",
            filename: "break-infinity",
            isVisible: { $0.infinityUnlocked }
        ),
        HelpSection(
            id: "infinity-dimensions",
            title: "无限维度",
            filename: "infinity-dimensions",
            isVisible: { $0.infinityUnlocked }
        ),
        HelpSection(
            id: "infinity-challenges",
            title: "无限挑战",
            filename: "infinity-challenges",
            isVisible: { $0.infinityUnlocked }
        ),
        HelpSection(
            id: "replicanti",
            title: "复制器",
            filename: "replicanti",
            isVisible: { $0.replicantiUnlocked }
        ),

        // MARK: Eternity tier

        HelpSection(
            id: "eternity",
            title: "永恒",
            filename: "eternity",
            isVisible: { $0.eternityUnlocked }
        ),
        HelpSection(
            id: "eternity-milestones",
            title: "永恒里程碑",
            filename: "eternity-milestones",
            isVisible: { $0.eternityUnlocked }
        ),
        HelpSection(
            id: "time-dimensions",
            title: "时间维度",
            filename: "time-dimensions",
            isVisible: { $0.eternityUnlocked }
        ),
        HelpSection(
            id: "time-studies",
            title: "时间研究",
            filename: "time-studies",
            isVisible: { $0.eternityUnlocked }
        ),
        HelpSection(
            id: "eternity-challenges",
            title: "永恒挑战",
            filename: "eternity-challenges",
            isVisible: { $0.eternityUnlocked }
        ),
        HelpSection(
            id: "time-dilation",
            title: "时间膨胀",
            filename: "time-dilation",
            isVisible: { $0.dilationUnlocked }
        ),
        HelpSection(
            id: "automator",
            title: "自动机",
            filename: "automator",
            isVisible: { $0.eternityUnlocked }
        ),

        // MARK: Reality tier

        HelpSection(
            id: "reality",
            title: "现实",
            filename: "reality",
            isVisible: { $0.realityUnlocked }
        ),
        HelpSection(
            id: "glyphs",
            title: "符文",
            filename: "glyphs",
            isVisible: { $0.realityUnlocked }
        ),
        HelpSection(
            id: "perks",
            title: "特权",
            filename: "perks",
            isVisible: { $0.realityUnlocked }
        ),
        HelpSection(
            id: "black-hole",
            title: "黑洞",
            filename: "black-hole",
            isVisible: { $0.realityUnlocked }
        ),

        // MARK: Celestials tier

        HelpSection(
            id: "celestials",
            title: "天神",
            filename: "celestials",
            isVisible: { $0.teresaUnlocked }
        ),
        HelpSection(
            id: "teresa",
            title: "特蕾莎，现实天神",
            filename: "teresa",
            isVisible: { $0.teresaUnlocked }
        ),
        HelpSection(
            id: "effarig",
            title: "鹿颈长，远古遗物天神",
            filename: "effarig",
            isVisible: { $0.effarigUnlocked }
        ),
        HelpSection(
            id: "advanced-glyph-mechanics",
            title: "高级符文机制",
            filename: "advanced-glyph-mechanics",
            isVisible: { $0.effarigUnlocked }
        ),
        HelpSection(
            id: "nameless-ones",
            title: "无名氏，时间天神",
            filename: "nameless-ones",
            isVisible: { $0.effarigEternityUnlocked }
        ),
        HelpSection(
            id: "tesseracts",
            title: "超立方体",
            filename: "tesseracts",
            isVisible: { $0.enslavedCompleted }
        ),
        HelpSection(
            id: "v",
            title: "V，成就天神",
            filename: "v",
            isVisible: { $0.vUnlocked }
        ),
        HelpSection(
            id: "ra",
            title: "太阳神，遗忘天神",
            filename: "ra",
            isVisible: { $0.raUnlocked }
        ),
        HelpSection(
            id: "glyph-alchemy-resources",
            title: "符文炼金术资源",
            filename: "glyph-alchemy-resources",
            isVisible: { $0.raUnlocked }
        ),
        HelpSection(
            id: "glyph-alchemy-reactions",
            title: "符文炼金术反应",
            filename: "glyph-alchemy-reactions",
            isVisible: { $0.raUnlocked }
        ),
        HelpSection(
            id: "imaginary-machines",
            title: "虚幻机器",
            filename: "imaginary-machines",
            isVisible: { $0.effarigEternityUnlocked }
        ),
        HelpSection(
            id: "laitela",
            title: "莱特拉，维度天神",
            filename: "laitela",
            isVisible: { $0.laitelaUnlocked }
        ),
        HelpSection(
            id: "continuum",
            title: "连续统",
            filename: "continuum",
            isVisible: { $0.laitelaUnlocked }
        ),
        HelpSection(
            id: "singularities",
            title: "奇点",
            filename: "singularities",
            isVisible: { $0.laitelaUnlocked }
        ),
        HelpSection(
            id: "pelle",
            title: "佩勒，反物质天神",
            filename: "pelle",
            isVisible: { $0.pelleUnlocked }
        ),
        HelpSection(
            id: "pelle-strikes",
            title: "佩勒打击",
            filename: "pelle-strikes",
            isVisible: { $0.pelleDoomed }
        ),
        HelpSection(
            id: "galaxy-generator",
            title: "星系生成器",
            filename: "galaxy-generator",
            isVisible: { $0.pelleDoomed }
        ),
    ]

    /// Filter sections visible for the given engine state.
    static func visibleSections(for engine: GameEngine) -> [HelpSection] {
        sections.filter { $0.isVisible(engine) }
    }
}
