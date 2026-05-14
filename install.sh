#!/bin/bash
# 一键安装脚本 - Open-Lobster 股票投资技能包

set -e

echo "🚀 安装 Open-Lobster 股票投资技能包..."
echo ""

WORKSPACE="$HOME/.openclaw/workspace"
SKILLS_DIR="$WORKSPACE/skills"
REPO_URL="https://github.com/AideYu/Open-Lobster"

# 检查 OpenClaw
if [ ! -d "$WORKSPACE" ]; then
    echo "❌ 错误：未找到 OpenClaw 工作目录"
    echo "请先安装 OpenClaw"
    exit 1
fi

# 创建临时目录
TEMP_DIR=$(mktemp -d)
echo "📦 下载技能包..."
curl -fsSL "$REPO_URL/archive/refs/tags/v1.0.0.tar.gz" -o "$TEMP_DIR/skills.tar.gz"

# 解压
echo "📂 解压文件..."
tar -xzf "$TEMP_DIR/skills.tar.gz" -C "$TEMP_DIR"

# 复制技能
echo "🔧 安装技能..."
mkdir -p "$SKILLS_DIR"
cp -r "$TEMP_DIR/Open-Lobster-1.0.0/skills/"* "$SKILLS_DIR/"

# 清理
rm -rf "$TEMP_DIR"

# 添加快捷命令
SHELL_RC="$HOME/.zshrc"
[ ! -f "$SHELL_RC" ] && SHELL_RC="$HOME/.bashrc"

if ! grep -q "invest=" "$SHELL_RC" 2>/dev/null; then
    echo "" >> "$SHELL_RC"
    echo "# Open-Lobster 投资助手" >> "$SHELL_RC"
    echo "alias invest='bash ~/.openclaw/workspace-stock-investor/skills/stock-analysis-pro/scripts/stock-analysis-pro.sh'" >> "$SHELL_RC"
    echo "✅ 快捷命令已添加"
fi

echo ""
echo "🎉 安装完成！"
echo ""
echo "下一步："
echo "1. 配置飞书：编辑 ~/.openclaw/workspace-stock-investor/skills/stock-analysis-pro/config.json"
echo "2. 配置持仓：编辑 ~/.openclaw/workspace-stock-investor/skills/stock-analysis-pro/shared-data/holdings.json"
echo "3. 加载命令：source ~/.zshrc"
echo "4. 开始使用：invest help"
echo ""