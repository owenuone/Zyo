#!/bin/bash
# 字游安装脚本（随 make dist 的压缩包分发）：bash install.sh
set -euo pipefail

dir="$(cd "$(dirname "$0")" && pwd)"
# 装在 ~/Library 的输入法在安全输入打开时会被系统置灰，所以装到 /Library（需要管理员密码）
target="/Library/Input Methods"
old="$HOME/Library/Input Methods/Zyo.app"

if [[ "$(uname -m)" != "arm64" ]]; then
    echo "只支持 Apple Silicon Mac" >&2
    exit 1
fi
major="$(sw_vers -productVersion | cut -d. -f1)"
if ((major < 26)); then
    echo "需要 macOS 26 或以上（当前 $(sw_vers -productVersion)）" >&2
    exit 1
fi

# 从网上或聊天工具收到的文件带隔离标记，ad-hoc 签名的 App 会被 Gatekeeper 拦下
xattr -dr com.apple.quarantine "$dir"

killall Zyo 2>/dev/null || true
sudo mkdir -p "$target"
sudo rm -rf "$target/Zyo.app"
sudo cp -R "$dir/Zyo.app" "$target/"
moved=false
if [[ -d "$old" ]]; then
    rm -rf "$old"
    moved=true
fi
echo "正在编译词库，约 10 秒…"
# 以当前用户身份运行，词库编译到 ~/Library/Application Support/Zyo；失败不影响安装，首次切换到字游时会再部署；插件的 glog 会打到 stderr，屏蔽掉
"$target/Zyo.app/Contents/MacOS/Zyo" --deploy 2>/dev/null || echo "词库编译失败，首次切换到字游时会自动部署"
"$dir/register" "$target/Zyo.app"

cat <<'EOF'

安装完成，接下来：
1. 系统设置 → 键盘 → 输入法 → 编辑 → + → 简体中文 → 字游
2. 系统设置 → 通用 → 语言与地区 → 翻译语言：下载「简体中文」和「英语」
   （也可以在菜单栏输入法图标 → 设置… 里下载）
3. 在输入法编辑页面打开「使用大写锁定键切换"ABC"输入法」，短按 Caps Lock 即可在字游和 ABC 之间切换。
如果输入法列表里找不到字游，注销重新登录一次。
EOF

if $moved; then
    echo
    echo "已删除旧版（~/Library/Input Methods/Zyo.app）。请注销重新登录一次，之后字游在安全输入时才不会变灰。"
fi
