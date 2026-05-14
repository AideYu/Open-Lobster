#!/bin/bash
# enable-cron.sh - 启用股票定时推送

echo "🚀 启用股票定时推送系统"
echo "========================"
echo ""

# 1. 创建日志目录
echo "1️⃣ 创建日志目录..."
mkdir -p ~/.openclaw/workspace/stocks/logs
echo "   ✅ 日志目录已创建"
echo ""

# 2. 创建Cron文件
echo "2️⃣ 创建Cron任务文件..."

CRON_CONTENT='# 股票分析自动推送
SHELL=/bin/bash
PATH=/usr/local/bin:/usr/bin:/bin

# 09:00 - 早晨开盘前
0 9 * * 2-6 /bin/bash '"$HOME"'/.openclaw/workspace/skills/stock-analysis-pro/scripts/stock-daily-routine.sh morning >> '"$HOME"'/.openclaw/workspace/stocks/logs/cron-morning.log 2>&1

# 21:30 - 美股开盘前  
30 21 * * 2-6 /bin/bash '"$HOME"'/.openclaw/workspace/skills/stock-analysis-pro/scripts/stock-daily-routine.sh premarket >> '"$HOME"'/.openclaw/workspace/stocks/logs/cron-premarket.log 2>&1

# 23:00 - 盘中观察
0 23 * * 2-6 /bin/bash '"$HOME"'/.openclaw/workspace/skills/stock-analysis-pro/scripts/stock-daily-routine.sh intraday >> '"$HOME"'/.openclaw/workspace/stocks/logs/cron-intraday.log 2>&1

# 02:00 - 收盘前
0 2 * * 3-7 /bin/bash '"$HOME"'/.openclaw/workspace/skills/stock-analysis-pro/scripts/stock-daily-routine.sh before-close >> '"$HOME"'/.openclaw/workspace/stocks/logs/cron-before-close.log 2>&1

# 05:00 - 每日收盘报告
0 5 * * 3-7 /usr/bin/python3 '"$HOME"'/.openclaw/workspace/skills/stock-analysis-pro/scripts/stock-report-pro.py daily >> '"$HOME"'/.openclaw/workspace/stocks/logs/cron-daily-report.log 2>&1

# 09:00 - 次日复盘
0 9 * * 3-7 /bin/bash '"$HOME"'/.openclaw/workspace/skills/stock-analysis-pro/scripts/stock-daily-routine.sh next-morning >> '"$HOME"'/.openclaw/workspace/stocks/logs/cron-next-morning.log 2>&1'

echo "$CRON_CONTENT" > /tmp/stock-cron.txt

echo "   ✅ Cron文件已创建"
echo ""

# 3. 安装Cron
echo "3️⃣ 安装Cron任务..."
crontab /tmp/stock-cron.txt

if [ $? -eq 0 ]; then
    echo "   ✅ Cron任务安装成功"
else
    echo "   ❌ Cron安装失败"
    echo "   请手动执行: crontab /tmp/stock-cron.txt"
fi
echo ""

# 4. 验证
echo "4️⃣ 验证安装..."
echo "   当前Cron任务:"
crontab -l | grep -E "stock-" | head -6
echo ""

# 5. 完成
echo "========================"
echo "✅ 定时推送已启用！"
echo ""
echo "📅 推送时间表:"
echo "  09:00  早晨开盘前"
echo "  21:30  美股开盘前"
echo "  23:00  盘中观察"
echo "  02:00  收盘前"
echo "  05:00  每日收盘报告"
echo "  09:00  次日复盘"
echo ""
echo "📊 查看日志:"
echo "  tail -f ~/.openclaw/workspace/stocks/logs/cron-*.log"
echo ""
echo "⚠️  如需关闭推送:"
echo "  crontab -r"
echo ""
