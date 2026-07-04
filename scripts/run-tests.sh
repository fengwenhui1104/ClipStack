#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "错误: 未找到 xcodebuild。请先安装完整 Xcode 并执行:"
  echo "  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"
  exit 1
fi

echo "==> 运行 ClipStack 单元测试"
xcodebuild test \
  -project ClipStack.xcodeproj \
  -scheme ClipStack \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO \
  | xcpretty 2>/dev/null || xcodebuild test \
  -project ClipStack.xcodeproj \
  -scheme ClipStack \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO

echo ""
echo "==> 单元测试完成"
echo ""
echo "请继续执行功能测试清单:"
echo "  docs/functional-test-checklist.md"
echo ""
echo "快速验证步骤:"
echo "  1. Xcode 运行 ClipStack (⌘R)"
echo "  2. 授权辅助功能 + 输入监控"
echo "  3. 复制文字 → ⌥V → Enter 粘贴"
