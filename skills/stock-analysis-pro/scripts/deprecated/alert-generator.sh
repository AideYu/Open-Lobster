#!/bin/bash
# alert-generator.sh - 持仓变动提醒生成器
# 根据变动类型生成并发送飞书提醒

WORKSPACE="$HOME/.openclaw/workspace"
CONFIG_FILE="$WORKSPACE/skills/iv-monitor/config.json"
LOG_FILE="$WORKSPACE/skills/stock-analysis-pro/logs/alert-generator.log"

mkdir -p "$(dirname "$LOG_FILE")"

# 读取参数
ALERT_TYPE=$1
SYMBOL=$2
CURRENT_PRICE=$3
PRICE_CHANGE=$4
CURRENT_PNL=$5
PNL_CHANGE=$6

TIME=$(date +"%H:%M")

echo "[$(date +"%Y-%m-%dT%H:%M:%S")] 生成提醒: $ALERT_TYPE" >> "$LOG_FILE"

# 读取飞书webhook
WEBHOOK=$(cat "$CONFIG_FILE" 2>/dev/null | grep '"feishu_webhook"' | cut -d'"' -f4)

if [ -z "$WEBHOOK" ]; then
    echo "[$(date +"%Y-%m-%dT%H:%M:%S")] 错误: 未配置飞书webhook" >> "$LOG_FILE"
    exit 1
fi

# 根据变动类型生成消息
case "$ALERT_TYPE" in
    "price_up"|*"+price_up"*)
        MSG="🚀 价格异动提醒 | ${TIME}

📈 ${SYMBOL}大涨 ${PRICE_CHANGE}%

当前价格: ${CURRENT_PRICE} USD
上次价格: $(echo "scale=2; $CURRENT_PRICE / (1 + $PRICE_CHANGE/100)" | bc 2>/dev/null || echo "-") USD

💰 持仓影响:
正股盈亏大幅改善

🎯 建议操作:
• 若持有PUT，考虑平仓锁定利润
• 可考虑启动Covered Call
• 关注是否突破关键阻力位

⚠️ 注意财报临近(3月10日)"
        ;;
        
    "price_down"|*"+price_down"*)
        MSG="⚠️ 价格异动提醒 | ${TIME}

📉 ${SYMBOL}大跌 ${PRICE_CHANGE}%

当前价格: ${CURRENT_PRICE} USD

🔴 风险提示:
• 股价快速下跌，关注支撑位4.40
• 检查是否需要止损
• PUT期权价值可能上升

💡 建议:
• 保持冷静，评估基本面变化
• 若跌破成本价4.88较多，考虑补仓或止损"
        ;;
        
    "pnl_change"|*"+pnl"*)
        if (( $(echo "$PNL_CHANGE > 0" | bc 2>/dev/null || echo "0") )); then
            PNL_MSG="盈亏改善 +$${PNL_CHANGE}"
        else
            PNL_MSG="盈亏恶化 -$${PNL_CHANGE}"
        fi
        
        MSG="💰 盈亏变动提醒 | ${TIME}

📊 ${PNL_MSG}

当前总盈亏: $${CURRENT_PNL}

💡 变动原因:
• ${SYMBOL}价格变化影响
• 期权价值波动

🎯 策略建议:
• 关注趋势是否持续
• 适时调整仓位"
        ;;
        
    "cash_warning"|*"+cash"*)
        MSG="⚠️ 资金风险警告 | ${TIME}

💸 可用资金不足: $${CURRENT_PRICE}

🔴 风险提示:
• 当前可用资金低于安全线($10,000)
• 可能影响后续操作
• PUT行权需准备$49,000

💡 建议:
• 准备追加资金
• 或提前处理部分期权仓位
• 优先处理风险敞口"
        ;;
        
    *)
        MSG="📊 持仓变动提醒 | ${TIME}

股票: ${SYMBOL}
当前价格: ${CURRENT_PRICE}

请关注持仓变化"
        ;;
esac

# 发送飞书通知
/usr/bin/curl -s -X POST "$WEBHOOK" \
    -H "Content-Type: application/json" \
    -d "{\"msg_type\":\"text\",\"content\":{\"text\":\"$MSG\"}}" \
    > /dev/null 2>&1

echo "[$(date +"%Y-%m-%dT%H:%M:%S")] 提醒已发送: $ALERT_TYPE" >> "$LOG_FILE"
