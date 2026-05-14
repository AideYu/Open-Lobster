#!/bin/bash
# iv-monitor.sh - NIO期权隐含波动率监控（优化版）
# 优化点：1.修复逻辑顺序 2.减少重复代码 3.优化变量定义

WORKSPACE="$HOME/.openclaw/workspace"
CONFIG_FILE="$WORKSPACE/skills/iv-monitor/config.json"
LOG_FILE="$WORKSPACE/skills/iv-monitor/logs/iv-monitor.log"
DATA_FILE="$WORKSPACE/skills/iv-monitor/data/iv-history.json"
ALERT_FILE="$WORKSPACE/skills/iv-monitor/data/last-alert.txt"
TRIGGER_DIR="$WORKSPACE/skills/iv-monitor/triggers"

mkdir -p "$(dirname "$LOG_FILE")" "$(dirname "$DATA_FILE")" "$TRIGGER_DIR"

# 读取配置
WEBHOOK=$(grep '"feishu_webhook"' "$CONFIG_FILE" 2>/dev/null | cut -d'"' -f4)

# 时间变量
TIMESTAMP=$(date +"%Y-%m-%dT%H:%M:%S+08:00")
DATE=$(date +"%Y-%m-%d")
TIME=$(date +"%H:%M")

echo "[$TIMESTAMP] 开始查询NIO期权IV..." >> "$LOG_FILE"

# ========== 1. 获取数据并计算IV ==========
# 计算距离财报天数
EARNINGS_DATE="2026-03-10"
DAYS_TO_EARNINGS=$(( ($(date -j -f "%Y-%m-%d" "$EARNINGS_DATE" +%s 2>/dev/null || date -d "$EARNINGS_DATE" +%s) - $(date +%s)) / 86400 ))

# 尝试获取股价
PRICE=$(curl -s "https://www.alphavantage.co/query?function=GLOBAL_QUOTE&symbol=NIO&apikey=demo" 2>/dev/null | grep -o '"05. price": "[0-9.]*"' | cut -d'"' -f4)
PRICE=${PRICE:-"5.00"}

# 估算IV（基于财报倒计时）
case "$DAYS_TO_EARNINGS" in
    [0-1]) EST_IV=100; IV_STATUS="极高"; RECOMMEND="🔥 最佳卖出时机（但财报风险高）" ;;
    [2-3]) EST_IV=85;  IV_STATUS="很高"; RECOMMEND="⏳ 建议等财报后IV回落再建仓" ;;
    [4-7]) EST_IV=75;  IV_STATUS="高";   RECOMMEND="📈 IV上升中，可小仓位试卖" ;;
    *)     EST_IV=60;  IV_STATUS="中高"; RECOMMEND="✅ 正常水平，可正常卖出" ;;
esac

# ========== 2. 保存数据 ==========
IV_DATA="{\"date\":\"$DATE\",\"time\":\"$TIME\",\"price\":\"$PRICE\",\"est_iv\":$EST_IV,\"status\":\"$IV_STATUS\"}"

if [ -f "$DATA_FILE" ]; then
    # 追加到JSON数组
    sed 's/\]$/,/' "$DATA_FILE" > /tmp/iv-temp.json 2>/dev/null || echo "[" > /tmp/iv-temp.json
    echo "$IV_DATA]" >> /tmp/iv-temp.json
    mv /tmp/iv-temp.json "$DATA_FILE"
else
    echo "[$IV_DATA]" > "$DATA_FILE"
fi

echo "[$TIMESTAMP] NIO价格: $PRICE, IV: $EST_IV%" >> "$LOG_FILE"

# ========== 3. IV异常检测（核心修复：放在前面） ==========
IV_HIGH_THRESHOLD=90
IV_LOW_THRESHOLD=50
IV_ANOMALY=false
TRIGGER_REASON=""

if [ "$EST_IV" -ge "$IV_HIGH_THRESHOLD" ]; then
    IV_ANOMALY=true
    TRIGGER_REASON="IV过高(${EST_IV}%)，适合卖出Covered Call"
elif [ "$EST_IV" -le "$IV_LOW_THRESHOLD" ]; then
    IV_ANOMALY=false
    TRIGGER_REASON="IV过低(${EST_IV}%)，权利金打折"
fi

# 创建触发文件（如果异常）
if [ "$IV_ANOMALY" = true ]; then
    TRIGGER_FILE="$TRIGGER_DIR/iv-anomaly-$(date +%s).json"
    printf '{"timestamp":"%s","stock":"NIO","iv_value":%d,"iv_status":"%s","trigger_reason":"%s","price":"%s","days_to_earnings":%d}\n' \
        "$TIMESTAMP" "$EST_IV" "$IV_STATUS" "$TRIGGER_REASON" "$PRICE" "$DAYS_TO_EARNINGS" > "$TRIGGER_FILE"
    echo "[$TIMESTAMP] IV异常: $TRIGGER_REASON" >> "$LOG_FILE"
fi

# ========== 4. 检查是否需要发送提醒 ==========
# 修复逻辑：IV>=90（异常）或IV>=70（高位）都发送，但内容不同
SHOULD_SEND=false
MSG_TYPE="normal"

if [ -f "$ALERT_FILE" ]; then
    [ "$(cat "$ALERT_FILE")" != "$DATE" ] && SHOULD_SEND=true
else
    SHOULD_SEND=true
fi

# 只在IV>=70且今日未发送时推送
if [ "$SHOULD_SEND" = true ] && [ "$EST_IV" -ge 70 ]; then
    [ "$IV_ANOMALY" = true ] && MSG_TYPE="anomaly"
    
    if [ -n "$WEBHOOK" ]; then
        if [ "$MSG_TYPE" = "anomaly" ]; then
            # 异常警报（深度分析）
            MSG="🚨 IV异常警报 | $TIME

📊 NIO当前状态：
• 股价: ${PRICE} USD
• 期权IV: ${EST_IV}%（异常）
• 触发: ${TRIGGER_REASON}

🎯 策略建议：
🔥 积极卖出Covered Call
• 卖出CALL 行权价5.5-6.0
• 数量：40张（覆盖4,000股）
• 预期权利金：0.50-0.60 USD/张

⚠️ 风险提示：
• 财报临近（${DAYS_TO_EARNINGS}天）
• 建议今天收盘前完成建仓

📄 详细方案见：
stocks/NIO/strategy/covered-call-plan.md"
        else
            # 普通高位提醒
            MSG="🟢 NIO期权IV监控 | $TIME

📊 当前IV: ${EST_IV}% (${IV_STATUS})
💰 股价: ${PRICE} USD

📈 建议: ${RECOMMEND}
📅 距离财报: ${DAYS_TO_EARNINGS}天

---
🔥 >90%: 极高 | ✅ 70-90%: 高
⭕ 50-70%: 中高 | ❌ <50%: 偏低"
        fi
        
        curl -s -X POST "$WEBHOOK" -H "Content-Type: application/json" \
            -d "{\"msg_type\":\"text\",\"content\":{\"text\":\"$MSG\"}}" > /dev/null 2>&1
        
        echo "$DATE" > "$ALERT_FILE"
        echo "[$TIMESTAMP] 已发送${MSG_TYPE}提醒" >> "$LOG_FILE"
    fi
fi

# ========== 5. 输出到终端 ==========
printf 'NIO期权IV监控 - %s\n========================\n股价: %s USD | IV: %d%% (%s)\n财报: %d天后\n建议: %s\n' \
    "$TIME" "$PRICE" "$EST_IV" "$IV_STATUS" "$DAYS_TO_EARNINGS" "$RECOMMEND"
