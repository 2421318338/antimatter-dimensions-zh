//
//  CloudConflictSheet.swift
//  AntiMatter
//
//  Shown when a cloud save conflict is detected (on foreground, on the
//  external-change notification, or on manual Sync now). Mirrors web's
//  `CloudSaveConflictModal.vue` — side-by-side comparison of Local vs
//  Cloud, with Keep local / Use cloud / Cancel actions.
//
//  The conflict itself is built in CloudSaveService.compareAndSurface and
//  observed via `engine.cloudSaveService?.pendingConflict`. Caller presents
//  this sheet with `.sheet(item:)` bound to that Identifiable optional.
//

import SwiftUI

struct CloudConflictSheet: View {
    let engine: GameEngine
    let conflict: CloudSaveConflict

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    summary
                    comparisonCards
                    warningBanner
                    actions
                }
                .padding()
            }
            .background(GameColor.baseBackground)
            .adaptiveSheetTitle("iCloud 冲突")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") {
                        engine.cloudSaveService?.dismissConflict()
                        dismiss()
                    }
                }
            }
        }
    }

    // MARK: - Summary

    private var summary: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(headline)
                .font(.headline)
            Text(body_)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private var headline: String {
        switch conflict.source {
        case .foreground:      "你的云存档已更改"
        case .externalChange:  "另一台设备刚刚保存"
        case .manualSync:      "槽位 \(conflict.slotId + 1) 与 iCloud 不同"
        }
    }

    private var body_: String {
        var parts: [String] = []
        let c = conflict.comparison
        if c.farther == -1 {
            parts.append("iCloud 的进度比本设备更多。")
        } else if c.farther == 1 {
            parts.append("本设备进度比 iCloud 更多。")
        }
        if c.hashMismatch {
            parts.append("自你上次同步后 iCloud 已更新。")
        }
        if c.differentName {
            parts.append("存档文件名不同。")
        }
        if parts.isEmpty {
            parts.append("选择要保留的版本以解决冲突。")
        }
        if let writer = conflict.cloudMetaWriter {
            parts.append("最后写入于 \(writer)。")
        }
        return parts.joined(separator: " ")
    }

    // MARK: - Comparison

    private var comparisonCards: some View {
        HStack(alignment: .top, spacing: 10) {
            sideCard(
                title: "本设备",
                accent: .white,
                meta: conflict.comparison.local,
                isBetter: isLocalBetter
            )
            sideCard(
                title: "iCloud",
                accent: GameColor.infinity,
                meta: conflict.comparison.cloud,
                isBetter: isCloudBetter
            )
        }
    }

    private func sideCard(title: String, accent: Color, meta: CloudSideMeta?, isBetter: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(accent)
                Spacer()
                if isBetter {
                    Text("AHEAD")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(GameColor.good.opacity(0.25), in: Capsule())
                        .foregroundStyle(GameColor.good)
                }
            }

            if let meta {
                VStack(alignment: .leading, spacing: 4) {
                    label("阶段", meta.stage.isEmpty ? "—" : meta.stage)
                    label("反物质", meta.antimatter)
                    if Int(meta.realities) ?? 0 > 0 {
                        label("现实次数", meta.realities)
                    } else if Int(meta.eternities) ?? 0 > 0 {
                        label("永恒次数", meta.eternities)
                    } else if Int(meta.infinitied) ?? 0 > 0 {
                        label("无限次数", meta.infinitied)
                    }
                    label("游玩时间", meta.realTimePlayed)
                    if !meta.saveFileName.isEmpty {
                        label("存档名称", meta.saveFileName)
                    }
                    if meta.lastUpdate > 0 {
                        label("最后更新", relativeDateString(ms: meta.lastUpdate))
                    }
                }
            } else {
                Text("Empty")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isBetter ? GameColor.good.opacity(0.5) : Color.white.opacity(0.15), lineWidth: 1)
        )
    }

    private func label(_ name: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(name)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Spacer(minLength: 6)
            Text(value)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    // MARK: - Warning

    @ViewBuilder
    private var warningBanner: some View {
        if isLosingProgress {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(GameColor.antimatter)
                Text("Choosing the smaller save will **lose progress** on this slot. Consider exporting the ahead version to clipboard first as a backup.")
                    .font(.caption)
                    .foregroundStyle(.white)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(GameColor.antimatter.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(GameColor.antimatter.opacity(0.5), lineWidth: 1)
            )
        }
    }

    // MARK: - Actions

    private var actions: some View {
        VStack(spacing: 10) {
            GameButton(borderColor: keepLocalBorder) {
                engine.cloudSaveService?.resolveConflictKeepLocal()
                dismiss()
            } label: {
                Text("Keep this device's save")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }

            GameButton(borderColor: useCloudBorder) {
                engine.cloudSaveService?.resolveConflictUseCloud()
                dismiss()
            } label: {
                Text("Use iCloud save")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }

            Button(role: .cancel) {
                engine.cloudSaveService?.dismissConflict()
                dismiss()
            } label: {
                Text("Cancel")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
        }
    }

    // MARK: - Derived

    private var isLocalBetter: Bool { conflict.comparison.farther == 1 }
    private var isCloudBetter: Bool { conflict.comparison.farther == -1 }

    /// True when either side is ahead and we're about to overwrite it —
    /// the user is about to actively lose progress in that direction.
    private var isLosingProgress: Bool {
        conflict.comparison.farther != 0
    }

    /// Green border when keeping local means keeping the ahead version;
    /// red-tinted when local is behind.
    private var keepLocalBorder: Color {
        isLocalBetter ? GameColor.good : GameColor.antimatter
    }

    private var useCloudBorder: Color {
        isCloudBetter ? GameColor.good : GameColor.antimatter
    }

    private func relativeDateString(ms: Double) -> String {
        guard ms > 0 else { return "never" }
        let date = Date(timeIntervalSince1970: ms / 1000)
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
