#!/bin/bash
# install-cron-manual.sh - 手动安装Cron

echo "🚀 股票定时推送 - 手动安装"
echo "==========================="
echo ""

# 显示当前状态
echo "📋 当前Cron状态:"
crontab -l 2>/dev/null || echo "  (暂无Cron任务)"
echo ""

# 创建Cron文件
echo "📝 创建Cron文件..."

cat > ~/.stock-cron.txt <>&1

# 检查安装结果
if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Cron任务安装成功！"
    echo ""
    echo "📅 已启用的推送时间:"
    echo "  09:00  - 早晨开盘前"
    echo "  21:30  - 美股开盘前"
    echo "  23:00  - 盘中观察"
    echo "  02:00  - 收盘前"
    echo "  05:00  - 每日收盘报告"
    echo "  09:00  - 次日复盘"
    echo ""
    echo "📊 查看当前Cron任务:"
    crontab -l | grep stock
    echo ""
    echo "📁 日志文件位置:"
    echo "  ~/.openclaw/workspace/stocks/logs/"
    echo ""
    echo "⚠️  如需卸载:"
    echo "  crontab -r"
else
    echo ""
    echo "❌ 安装失败"
    echo "请手动执行: crontab ~/.stock-cron.txt"
fi
