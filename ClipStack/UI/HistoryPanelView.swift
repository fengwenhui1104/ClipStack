import SwiftUI
import Combine

struct VisualEffectBackground: NSViewRepresentable {
    @Environment(\.colorScheme) private var colorScheme

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = colorScheme == .dark ? .hudWindow : .popover
    }
}

struct HistoryCardView: View {
    let item: HistoryItem
    let isSelected: Bool

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            if item.type == .image, let image = loadThumbnail() {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            Text(item.type == .text ? item.displayText : "图片")
                .font(.system(size: 14))
                .foregroundStyle(.primary)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.05))
        )
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.accentColor, lineWidth: 2)
            }
        }
    }

    private func loadThumbnail() -> NSImage? {
        guard FileManager.default.fileExists(atPath: item.preview) else { return nil }
        return NSImage(contentsOfFile: item.preview)
    }
}

struct HistoryPanelView: View {
    @ObservedObject var store: HistoryStore
    @Binding var selectedIndex: Int
    let onPaste: (HistoryItem) -> Void
    let onClearAll: () -> Void
    let onClose: () -> Void

    var body: some View {
        ZStack {
            VisualEffectBackground()
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(spacing: 0) {
                header
                Divider().opacity(0.3)
                if store.items.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(Array(store.items.enumerated()), id: \.element.id) { index, item in
                                HistoryCardView(item: item, isSelected: index == selectedIndex)
                                    .contentShape(RoundedRectangle(cornerRadius: 10))
                                    .onTapGesture {
                                        selectedIndex = index
                                        onPaste(item)
                                    }
                            }
                        }
                        .padding(12)
                    }
                }
            }
        }
        .frame(width: PanelPositioner.panelWidth)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.primary.opacity(0.12), lineWidth: 1)
        }
    }

    private var header: some View {
        HStack {
            Text("剪贴板")
                .font(.system(size: 15, weight: .semibold))
            Spacer()
            Button("全部清除") {
                onClearAll()
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .disabled(store.items.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Text("暂无历史记录")
                .foregroundStyle(.secondary)
            Text("复制文字或图片后会出现在这里")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
        .padding()
    }
}

struct PermissionGuideView: View {
    @ObservedObject var permissionManager: PermissionManager
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("ClipStack 需要系统权限")
                .font(.title2.bold())

            Text("ClipStack 使用 ⌥V 唤起剪贴板历史，并在选择后自动粘贴。")
                .foregroundStyle(.secondary)

            Text("两项都需要开启。若列表中没有 ClipStack：点 + → ⌘⇧G 粘贴 Debug 路径 → 选 ClipStack.app")
                .font(.caption)
                .foregroundStyle(.secondary)

            permissionRow(
                title: "辅助功能（必须）",
                subtitle: "选中后自动 ⌘V 粘贴",
                granted: permissionManager.hasAccessibility,
                actionTitle: "打开设置",
                action: permissionManager.openAccessibilitySettings
            )

            permissionRow(
                title: "输入监控（必须）",
                subtitle: "⌥V 全局快捷键",
                granted: permissionManager.hasInputMonitoring,
                actionTitle: "打开设置",
                action: permissionManager.openInputMonitoringSettings
            )

            if permissionManager.allGranted {
                Text("✓ 权限已就绪，可以关闭此窗口并使用 ⌥V")
                    .foregroundStyle(.green)
                    .font(.callout)
            } else {
                Text("⚠ 授权后请回到此窗口点「刷新状态」，或切换回 ClipStack 窗口")
                    .foregroundStyle(.orange)
                    .font(.callout)
            }

            HStack {
                Button("退出应用") {
                    NSApplication.shared.terminate(nil)
                }
                Spacer()
                Button("触发授权请求") {
                    permissionManager.requestAccessibility()
                    permissionManager.requestInputMonitoring()
                }
                Button("刷新状态") {
                    permissionManager.refresh()
                }
                Button("关闭") {
                    onDismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 480)
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            permissionManager.refresh()
        }
    }

    private func permissionRow(
        title: String,
        subtitle: String,
        granted: Bool,
        actionTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(granted ? "已授权" : "未授权")
                    .font(.caption)
                    .foregroundStyle(granted ? .green : .orange)
            }
            Spacer()
            Button(actionTitle, action: action)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.05)))
    }
}
