#!/bin/bash
# strategy-tracker.sh - 策略执行跟踪
# 监控策略执行情况，自动更新进度

WORKSPACE="$HOME/.openclaw/workspace"
STOCKS_DIR="$WORKSPACE/stocks/NIO"
STRATEGY_DIR="$STOCKS_DIR/strategy"
DATA_FILE="$WORKSPACE/skills/stock-analysis-pro/shared-data/holdings.json"
LOG_FILE="$WORKSPACE/skills/stock-analysis-pro/logs/strategy-tracker.log"

mkdir -p "$(dirname "$LOG_FILE")"

TIMESTAMP=$(date +"%Y-%m-%dT%H:%M:%S+08:00")
DATE=$(date +"%Y-%m-%d")
TARGET_QUANTITY="40"
TARGET_PREMIUM="1800"
EXECUTED_COUNT="0"
COMPLETION_PERCENT="0"
COVERED_CALL_STATUS="未检查"
PUT_STATUS="未检查"
PUT_RISK_NOTE="暂无近期 PUT 到期压力"
STRATEGY_ALERT_SENT="否"
PUT_ALERT_SENT="否"

echo "[$TIMESTAMP] 策略跟踪检查开始..." >> "$LOG_FILE"

# 读取当前持仓
if [ -f "$DATA_FILE" ]; then
    CURRENT_PRICE=$(cat "$DATA_FILE" | grep '"current_price"' | grep -o '[0-9.]*' | head -1 || echo "4.88")
else
    CURRENT_PRICE="4.88"
fi

# 检查Covered Call策略
covered_call_file="$STRATEGY_DIR/covered-call-plan.md"
if [ -f "$covered_call_file" ]; then
    echo "[$TIMESTAMP] 检查Covered Call策略..." >> "$LOG_FILE"
    
    # 读取策略目标
    TARGET_QUANTITY=$(grep -Eo "每月数量.*[0-9]+" "$covered_call_file" | grep -Eo "[0-9]+" | head -1 || true)
    TARGET_PREMIUM=$(grep -Eo "月度权利金.*[0-9]+" "$covered_call_file" | grep -Eo "[0-9]+" | head -1 || true)
    TARGET_QUANTITY=${TARGET_QUANTITY:-"40"}
    TARGET_PREMIUM=${TARGET_PREMIUM:-"1800"}
    
    # 统计本月已执行数量
    CURRENT_MONTH=$(date +"%Y-%m")
    EXECUTED_COUNT=$(grep -c "^| $CURRENT_MONTH" "$covered_call_file" 2>/dev/null || echo "0")
    
    if [ "$TARGET_QUANTITY" -gt 0 ]; then
        COMPLETION_PERCENT=$(( EXECUTED_COUNT * 100 / TARGET_QUANTITY ))
    fi
    echo "[$TIMESTAMP] Covered Call - 目标: ${TARGET_QUANTITY}张, 已执行: ${EXECUTED_COUNT}张" >> "$LOG_FILE"
    COVERED_CALL_STATUS="目标 ${TARGET_QUANTITY} 张 | 已执行 ${EXECUTED_COUNT} 张 | 完成度 ${COMPLETION_PERCENT}% | 月度权利金目标 ~$${TARGET_PREMIUM}"
    
    # 如果完成度低于50%，发送提醒
    if [ "$EXECUTED_COUNT" -lt "20" ] && [ "$(date +%d)" -gt "15" ]; then
        echo "[$TIMESTAMP] ⚠️ 本月Covered Call进度滞后" >> "$LOG_FILE"
        STRATEGY_ALERT_SENT="是"
        
        # 发送飞书提醒
        CONFIG_FILE="$WORKSPACE/skills/iv-monitor/config.json"
        WEBHOOK=$(cat "$CONFIG_FILE" 2>/dev/null | grep '"feishu_webhook"' | cut -d'"' -f4)
        
        if [ -n "$WEBHOOK" ]; then
            MSG="📊 策略执行提醒

Covered Call进度滞后：
• 本月目标：${TARGET_QUANTITY}张
• 已执行：${EXECUTED_COUNT}张
• 完成度：${EXECUTED_COUNT}0%

💡 当前IV适合建仓：
• NIO价格：$${CURRENT_PRICE}
• 建议：卖出CALL 6.0 / 4月
• 数量：40张

⏰ 距离月底还有 $(expr 31 - $(date +%d)) 天"

            /usr/bin/curl -s -X POST "$WEBHOOK" \
                -H "Content-Type: application/json" \
                -d "{\"msg_type\":\"text\",\"content\":{\"text\":\"$MSG\"}}" \
                > /dev/null 2>&1
            
            echo "[$TIMESTAMP] 已发送策略提醒" >> "$LOG_FILE"
        fi
    fi
else
    COVERED_CALL_STATUS="未找到 covered-call-plan.md"
fi

# 检查PUT到期风险
put_file="$STRATEGY_DIR/put-management.md"
if [ -f "$put_file" ]; then
    echo "[$TIMESTAMP] 检查PUT风险管理..." >> "$LOG_FILE"
    
    # 计算距离5月16日的天数
    EXPIRY_DATE="2026-05-16"
    TODAY=$(date +%Y-%m-%d)
    DAYS_TO_EXPIRY=$(( ($(date -j -f "%Y-%m-%d" "$EXPIRY_DATE" +%s 2>/dev/null || date -d "$EXPIRY_DATE" +%s) - $(date +%s)) / 86400 ))
    PUT_RISK_NOTE="${EXPIRY_DATE} 到期，剩余 ${DAYS_TO_EXPIRY} 天"
    
    echo "[$TIMESTAMP] PUT到期倒计时: ${DAYS_TO_EXPIRY}天" >> "$LOG_FILE"
    PUT_STATUS="到期日 ${EXPIRY_DATE} | 剩余 ${DAYS_TO_EXPIRY} 天"
    
    # 如果少于30天，发送提醒
    if [ "$DAYS_TO_EXPIRY" -le "30" ] && [ "$DAYS_TO_EXPIRY" -gt "0" ]; then
        # 每周提醒一次
        if [ "$(date +%u)" = "1" ]; then  # 周一提醒
            PUT_ALERT_SENT="是"
            CONFIG_FILE="$WORKSPACE/skills/iv-monitor/config.json"
            WEBHOOK=$(cat "$CONFIG_FILE" 2>/dev/null | grep '"feishu_webhook"' | cut -d'"' -f4)
            
            if [ -n "$WEBHOOK" ]; then
                MSG="⚠️ PUT到期风险提醒

PUT 7.0 (5月16日) 到期倒计时：
• 剩余天数：${DAYS_TO_EXPIRY}天
• 持仓：-70张
• 行权价：$7.0

🔴 风险提示：
• 如果被行权，需资金$49,000
• 当前可用资金需确认

💡 建议操作：
• 财报后若股价>$5.5，买回部分PUT
• 或准备充足资金应对行权

📄 详细方案见：
stocks/NIO/strategy/put-management.md"

                /usr/bin/curl -s -X POST "$WEBHOOK" \
                    -H "Content-Type: application/json" \
                    -d "{\"msg_type\":\"text\",\"content\":{\"text\":\"$MSG\"}}" \
                    > /dev/null 2>&1
                
                echo "[$TIMESTAMP] 已发送PUT到期提醒" >> "$LOG_FILE"
            fi
        fi
    fi
else
    PUT_STATUS="未找到 put-management.md"
fi

echo "[$TIMESTAMP] 策略跟踪检查完成" >> "$LOG_FILE"

cat <<EOF
策略执行跟踪完成

## Covered Call
- ${COVERED_CALL_STATUS}
- 当前 NIO 价格：$${CURRENT_PRICE}
- 本轮提醒是否发送：${STRATEGY_ALERT_SENT}

## PUT 风险
- ${PUT_STATUS}
- 风险备注：${PUT_RISK_NOTE}
- 本轮提醒是否发送：${PUT_ALERT_SENT}
EOF
