#!/bin/bash
# push-to-feishu.sh - 推送到当前飞书对话

# 这个脚本的作用是生成消息内容
# 实际发送需要在飞书对话中执行

MODE=$1

case "$MODE" in
    "price")
        SYMBOL=${2:-"NIO"}
        echo "📊 正在查询 ${SYMBOL} 行情并准备推送..."
        bash "$(dirname "$0")/stock-quote" "$SYMBOL"
        echo ""
        echo "💡 已准备好消息内容，将在当前对话中发送"
        ;;
        
    "chart")
        SYMBOL=${2:-"NIO"}
        DAYS=${3:-30}
        echo "📈 正在生成 ${SYMBOL} ${DAYS}天图表..."
        python3 "$(dirname "$0")/stock-chart.py" "$SYMBOL" "$DAYS"
        echo ""
        echo "💡 图表已生成，文字版图表可粘贴到飞书"
        ;;
        
    "earnings")
        bash "$(dirname "$0")/earnings-calendar" --portfolio
        echo ""
        echo "💡 财报日历已准备好"
        ;;
        
    "test")
        echo "🧪 测试消息推送"
        echo "================================"
        echo "📱 股票助手测试消息"
        echo "时间: $(date '+%Y-%m-%d %H:%M:%S')"
        echo ""
        echo "如果看到这条消息，说明推送功能正常！"
        echo "================================"
        ;;
        
    *)
        echo "飞书推送助手"
        echo ""
        echo "用法: push-to-feishu.sh <模式> [参数]"
        echo ""
        echo "模式:"
        echo "  price [股票代码]     - 推送股价行情 (默认NIO)"
        echo "  chart [股票] [天数]  - 推送K线图 (默认NIO 30天)"
        echo "  earnings             - 推送财报日历"
        echo "  test                 - 测试推送"
        echo ""
        echo "示例:"
        echo "  push-to-feishu.sh price NIO"
        echo "  push-to-feishu.sh chart TSLA 60"
        echo "  push-to-feishu.sh earnings"
        ;;
esac
