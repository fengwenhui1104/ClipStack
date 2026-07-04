# ClipStack

macOS 极简剪贴板历史工具，类似 Windows 11 自带剪贴板：只记录文字和图片，零配置，选中即粘贴。

## 功能

- 后台常驻（无 Dock 图标、无菜单栏）
- **⌥V** 在鼠标附近唤起/关闭历史面板
- 自动记录最近 **25 条**文字与图片历史
- Win 11 风格卡片 UI，跟随系统浅/深色主题
- 选中条目后自动粘贴（写入剪贴板 + 模拟 ⌘V）
- 支持键盘导航：↑↓ 选择、Enter 粘贴、Esc 关闭

## 系统要求

- macOS 13.0+
- Xcode 15+（编译）

## 分享给同事/朋友

无需 Apple Developer 账号，本地打包即可：

```bash
./scripts/package-for-sharing.sh
```

产物在 `dist/` 目录：

- `ClipStack-1.0-macOS.zip` — 发给对方
- `安装说明.md` — 可一并发送或打包在 zip 同目录

**你需要做的：** 运行脚本 → 把 zip 发给同事（飞书/微信/邮件均可）

**对方需要做的：** 解压 → 拖入应用程序 → **右键打开** → 授权两项权限 → 用 ⌥V

详细步骤见 [docs/INSTALL-for-friends.md](docs/INSTALL-for-friends.md)

## 安装（开发者）

1. 用 Xcode 打开 `ClipStack.xcodeproj`
2. 选择 **ClipStack** scheme，编译运行（⌘R）
3. 或将编译产物 `ClipStack.app` 拖入「应用程序」文件夹

## 首次启动权限

首次运行会弹出权限引导窗口，需要在 **系统设置 → 隐私与安全性** 中授权：

| 权限 | 用途 |
|------|------|
| **辅助功能** | 选择条目后自动模拟 ⌘V 粘贴 |
| **输入监控** | 全局快捷键 ⌥V |

授权完成后 App 静默后台运行，之后仅通过 ⌥V 使用。

## 快捷键

| 快捷键 | 行为 |
|--------|------|
| **⌥V** | 唤起 / 关闭历史面板 |
| **↑ / ↓** | 切换选中条目 |
| **Enter** | 粘贴选中条目 |
| **Esc** | 关闭面板 |

## 数据存储

```
~/Library/Application Support/ClipStack/
├── history.db
├── images/
└── thumbnails/
```

## 测试

### 单元测试

```bash
xcodebuild test \
  -project ClipStack.xcodeproj \
  -scheme ClipStack \
  -destination 'platform=macOS'
```

覆盖模块：`HistoryStore`、`PanelPositioner`、`PasteboardContentParser`、`ContentHasher`

### 功能测试

参见 [docs/functional-test-checklist.md](docs/functional-test-checklist.md)

```bash
./scripts/run-tests.sh
```

## 退出应用

- 权限引导窗口中的「退出应用」按钮
- 或活动监视器中退出 ClipStack

## 已知限制

- 部分 App（Terminal、部分 Electron 应用）可能无法接收模拟 ⌘V
- Secure Input 场景（密码框）下粘贴可能被系统拦截
- v1 不支持 Pin 固定、单条删除、Finder 文件复制

## 项目结构

```
ClipStack/
├── ClipStack/           # 主应用源码
├── ClipStackTests/      # 单元测试
├── docs/                # 功能测试清单
└── scripts/             # 测试脚本
```

## License

MIT
