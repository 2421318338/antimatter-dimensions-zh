//
//  CloudSyncSection.swift
//  AntiMatter
//
//  iCloud sync toggle + Sync Now button for the Options tab. Actual sync
//  behaviour lives in CloudSaveService; this view only surfaces state and
//  exposes the two user actions (enable toggle, manual sync).
//

import SwiftUI

struct CloudSyncSection: View {
    let engine: GameEngine

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("iCloud Sync")
                    .font(.headline)
                Spacer()
                if let service = engine.cloudSaveService, service.isSyncing || service.isUploading {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            if let service = engine.cloudSaveService {
                Toggle(isOn: Binding(
                    get: { service.syncEnabled },
                    set: { newValue in handleToggle(newValue, service: service) }
                )) {
                    Text("Sync saves via iCloud")
                        .font(.subheadline.weight(.medium))
                }
                .tint(GameColor.good)

                Text(descriptionText(for: service))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if service.syncEnabled {
                    GameButton(borderColor: GameColor.infinity, isEnabled: !service.isSyncing) {
                        service.syncNow()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.triangle.2.circlepath.icloud")
                            Text("Sync now")
                        }
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }

                    if let lastSynced = service.lastSyncedAt {
                        Text("上次检查：\(relativeString(lastSynced))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            } else {
                Text("iCloud service not yet ready — try again in a moment.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private func handleToggle(_ newValue: Bool, service: CloudSaveService) {
        if newValue {
            service.requestEnableSync { ok in
                if !ok {
                    // User cancelled or iCloud unavailable — no-op.
                }
            }
        } else {
            service.disableSync()
        }
    }

    private func descriptionText(for service: CloudSaveService) -> String {
        if !service.isAvailable {
            return "在“设置”中登录 iCloud 以启用存档同步。"
        }
        if !service.syncEnabled {
            return "让此槽位在你的 iPhone 和 iPad 间保持同步。默认关闭 — 除非开启，否则你的进度不会离开设备。"
        }
        return "每次保存后上传当前激活槽位，并在打开应用时与 iCloud 协调。发生冲突时会提示你选择；本地进度绝不会被静默覆盖。"
    }

    private func relativeString(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
