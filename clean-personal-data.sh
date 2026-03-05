#!/bin/bash
# clean-personal-data.sh - 清理技能包中的个人数据
# 用法: ./clean-personal-data.sh --auto

set -e

if [ "$1" != "--auto" ]; then
    # 显示检查报告模式
    bash "$(dirname $0)/clean-personal-data.sh" 2>/dev/null || true
    exit 0
fi

echo "🧹 开始自动清理个人数据..."
echo ""

SKILLS_PACK="${SKILLS_PACK:-$HOME/.openclaw/workspace/skills-pack}"
cd "$SKILLS_PACK"

# ========== 清理 SKILL.md 文件 ==========
echo "📄 清理 SKILL.md..."

# stock-analysis/SKILL.md - 替换示例数据
if [ -f "skills/stock-analysis/SKILL.md" ]; then
    sed -i '' 's/"shares": 14800/"shares": 1000/g' skills/stock-analysis/SKILL.md 2>/dev/null || true
    sed -i '' 's/"cost_basis": 4.88/"cost_basis": 5.00/g' skills/stock-analysis/SKILL.md 2>/dev/null || true
    sed -i '' 's/"current_price": 4.88/"current_price": 5.00/g' skills/stock-analysis/SKILL.md 2>/dev/null || true
    echo "  ✅ stock-analysis/SKILL.md"
fi

# stock-analysis-pro/SKILL.md - 替换示例数据
if [ -f "skills/stock-analysis-pro/SKILL.md" ]; then
    sed -i '' 's/76098\.88/100000.00/g' skills/stock-analysis-pro/SKILL.md 2>/dev/null || true
    sed -i '' 's/15352\.34/50000.00/g' skills/stock-analysis-pro/SKILL.md 2>/dev/null || true
    sed -i '' 's/"shares": 14800/"shares": 1000/g' skills/stock-analysis-pro/SKILL.md 2>/dev/null || true
    sed -i '' 's/"cost_basis": 4.88/"cost_basis": 5.00/g' skills/stock-analysis-pro/SKILL.md 2>/dev/null || true
    sed -i '' 's/"current_price": 4.88/"current_price": 5.00/g' skills/stock-analysis-pro/SKILL.md 2>/dev/null || true
    echo "  ✅ stock-analysis-pro/SKILL.md"
fi

# ========== 清理脚本文件 ==========
echo ""
echo "🔧 清理脚本文件..."

# iv-monitor.sh - 替换默认股价
if [ -f "skills/iv-monitor/scripts/iv-monitor.sh" ]; then
    sed -i '' 's/PRICE=\${PRICE:-"4.88"}/PRICE=${PRICE:-"5.00"}/g' skills/iv-monitor/scripts/iv-monitor.sh 2>/dev/null || true
    echo "  ✅ iv-monitor/scripts/iv-monitor.sh"
fi

# ========== 清理其他文件 ==========
echo ""
echo "📁 清理其他文件..."

# 删除可能包含个人数据的其他文件
find skills -name "*.log" -delete 2>/dev/null || true
find skills -name "*.backup*" -delete 2>/dev/null || true
find skills -name ".DS_Store" -delete 2>/dev/null || true

# 清理git历史（如果有）
if [ -d ".git" ]; then
    echo "  🗑️  清理git历史..."
    rm -rf .git
    git init >/dev/null 2>&1
    git add . >/dev/null 2>&1
    git commit -m "Initial commit - cleaned personal data" >/dev/null 2>&1
    echo "  ✅ git历史已重置"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "✅ 个人数据清理完成！"
echo ""
echo "📋 清理内容："
echo "  • 持仓数量 → 替换为示例数据(1000股)"
echo "  • 成本价格 → 替换为示例价格(5.00)"
echo "  • 账户资产 → 替换为示例金额(100000)"
echo "  • 日志文件 → 已删除"
echo "  • git历史 → 已重置"
echo ""
echo "🔍 建议操作："
echo "  1. 再次检查 skills/*/SKILL.md 确保无个人数据"
echo "  2. 确认 install/install-stock-skills.sh 使用模板数据"
echo "  3. 然后上传到GitHub分享"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
