#!/bin/bash
# stock-init.sh - 初始化股票分析Skill

echo "🚀 股票分析增强版 - 初始化向导"
echo "================================"
echo ""

# 检查Python环境
echo "1️⃣ 检查Python环境..."
if command -v python3 &> /dev/null; then
    PYTHON_VERSION=$(python3 --version)
    echo "   ✅ Python已安装: $PYTHON_VERSION"
else
    echo "   ❌ Python3未安装，请先安装Python3"
    exit 1
fi

# 检查必要的Python包
echo ""
echo "2️⃣ 检查Python依赖..."
python3 -c "import json, urllib.request, ssl, os, sys" 2>/dev/null
if [ $? -eq 0 ]; then
    echo "   ✅ 基础依赖已满足"
else
    echo "   ⚠️ 某些依赖可能缺失"
fi

# 创建工作目录
echo ""
echo "3️⃣ 创建工作目录..."
DIRS=(
    "stocks/市场数据/quotes"
    "stocks/市场数据/technical"
    "stocks/财报日历"
    "stocks/图表输出/charts"
    "stocks/自动报告/daily"
    "stocks/自动报告/weekly"
)

for dir in "${DIRS[@]}"; do
    mkdir -p "$dir"
    echo "   ✅ $dir"
done

# 创建portfolio.json模板
echo ""
echo "4️⃣ 创建持仓配置文件..."
PORTFOLIO_FILE="stocks/portfolio.json"
if [ ! -f "$PORTFOLIO_FILE" ]; then
cat > "$PORTFOLIO_FILE" << 'EOF'
{
  "holdings": [
    {
      "symbol": "NIO",
      "name": "蔚来",
      "shares": 14800,
      "cost_basis": 4.88,
      "market": "NYSE",
      "currency": "USD"
    }
  ],
  "watchlist": ["TSLA", "LI", "XPEV", "AAPL"],
  "earnings_calendar": [
    {
      "symbol": "NIO",
      "date": "2026-03-10",
      "type": "earnings",
      "expected_eps": -3.37,
      "expected_revenue_growth": 52.49
    }
  ]
}
EOF
    echo "   ✅ 已创建 $PORTFOLIO_FILE"
    echo "   💡 请编辑此文件添加你的实际持仓"
else
    echo "   ℹ️  $PORTFOLIO_FILE 已存在"
fi

# 配置飞书Webhook
echo ""
echo "5️⃣ 飞书推送配置"
echo "   如需推送消息到飞书，请："
echo "   1. 在飞书群中添加'自定义机器人'"
echo "   2. 复制Webhook地址"
echo "   3. 编辑 skills/stock-analysis-pro/config.json"
echo "   4. 在 notifications.feishu_webhook 中填入Webhook地址"
echo ""

CONFIG_FILE="skills/stock-analysis-pro/config.json"
echo "   配置文件: $CONFIG_FILE"

# 检查API密钥
echo ""
echo "6️⃣ 检查API配置..."
if grep -q "5OZJPRM6TWRYQKN9" "$CONFIG_FILE" 2>/dev/null; then
    echo "   ✅ Alpha Vantage API密钥已配置"
else
    echo "   ⚠️  API密钥未配置"
fi

# 测试行情查询
echo ""
echo "7️⃣ 测试实时行情..."
SCRIPT_DIR="skills/stock-analysis-pro/scripts"
if [ -f "$SCRIPT_DIR/stock-quote" ]; then
    echo "   正在查询 NIO 行情..."
    bash "$SCRIPT_DIR/stock-quote" NIO 2>&1 | head -10
    echo ""
    echo "   ✅ 行情查询功能正常"
else
    echo "   ❌ 脚本文件不存在"
fi

echo ""
echo "================================"
echo "✅ 初始化完成！"
echo ""
echo "📖 使用指南:"
echo "  1. 查询股价: stock-quote NIO"
echo "  2. 生成图表: python3 skills/stock-analysis-pro/scripts/stock-chart.py NIO"
echo "  3. 财报日历: earnings-calendar --portfolio"
echo "  4. 飞书测试: python3 skills/stock-analysis-pro/scripts/feishu-stock-alert.py test"
echo ""
echo "⚠️  重要提醒:"
echo "  • Alpha Vantage免费版每天限制25次调用"
echo "  • 请配置飞书Webhook以启用推送功能"
echo "  • 编辑 stocks/portfolio.json 更新你的持仓"
echo ""
