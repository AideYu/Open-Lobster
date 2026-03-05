#!/bin/bash
# update-strategy.sh - 更新策略执行记录
# 记录策略执行情况，自动更新进度

WORKSPACE="$HOME/.openclaw/workspace"
STRATEGY_DIR="$WORKSPACE/stocks/NIO/strategy"
LOG_FILE="$WORKSPACE/skills/stock-analysis-pro/logs/strategy-update.log"

mkdir -p "$(dirname "$LOG_FILE")"

# 参数
STRATEGY_TYPE=$1      # covered-call 或 put-management
ACTION=$2             # execute / close / update
QUANTITY=$3           # 数量
PRICE=$4              # 价格（可选）

DATE=$(date +"%Y-%m-%d")
TIME=$(date +"%H:%M")

echo "[$DATE $TIME] 更新策略: $STRATEGY_TYPE, 动作: $ACTION" >> "$LOG_FILE"

# 确定策略文件
if [ "$STRATEGY_TYPE" = "covered-call" ]; then
    STRATEGY_FILE="$STRATEGY_DIR/covered-call-plan.md"
    STRATEGY_NAME="Covered Call"
elif [ "$STRATEGY_TYPE" = "put-management" ]; then
    STRATEGY_FILE="$STRATEGY_DIR/put-management.md"
    STRATEGY_NAME="PUT管理"
else
    echo "错误: 未知策略类型 $STRATEGY_TYPE" >> "$LOG_FILE"
    exit 1
fi

if [ ! -f "$STRATEGY_FILE" ]; then
    echo "错误: 策略文件不存在 $STRATEGY_FILE" >> "$LOG_FILE"
    exit 1
fi

# 添加执行记录
case "$ACTION" in
    "execute")
        # 在执行记录表格中添加新行
        if [ -n "$QUANTITY" ] && [ -n "$PRICE" ]; then
            # 在表格末尾添加新行（使用awk避免sed问题）
            awk -v date="$DATE" -v qty="$QUANTITY" -v price="$PRICE" '
                /\|------\|/ {
                    print
                    printf "| %s | 卖出CALL | %s张 | %s | ✅ 已执行 |\n", date, qty, price
                    next
                }
                { print }
            ' "$STRATEGY_FILE" > "$STRATEGY_FILE.tmp" && mv "$STRATEGY_FILE.tmp" "$STRATEGY_FILE"
            echo "✅ 已记录: ${STRATEGY_NAME} ${QUANTITY}张 @ ${PRICE}"
            echo "[$DATE $TIME] 记录执行: ${QUANTITY}张 @ ${PRICE}" >> "$LOG_FILE"
        else
            echo "用法: update-strategy.sh covered-call execute 40 0.60"
            exit 1
        fi
        ;;
    "close")
        # 标记策略关闭或调整
        echo "" >> "$STRATEGY_FILE"
        echo "**更新记录 ${DATE}**: 策略调整或关闭" >> "$STRATEGY_FILE"
        echo "✅ 已更新策略状态"
        echo "[$DATE $TIME] 更新策略状态: closed" >> "$LOG_FILE"
        ;;
    "update")
        # 更新策略参数
        echo "" >> "$STRATEGY_FILE"
        echo "**参数更新 ${DATE}**: 数量调整为${QUANTITY}" >> "$STRATEGY_FILE"
        echo "✅ 已更新策略参数"
        echo "[$DATE $TIME] 更新策略参数: ${QUANTITY}" >> "$LOG_FILE"
        ;;
    *)
        echo "错误: 未知动作 $ACTION"
        echo "用法: update-strategy.sh [covered-call|put-management] [execute|close|update] [数量] [价格]"
        exit 1
        ;;
esac

# 发送飞书通知
CONFIG_FILE="$WORKSPACE/skills/iv-monitor/config.json"
WEBHOOK=$(cat "$CONFIG_FILE" 2>/dev/null | grep '"feishu_webhook"' | cut -d'"' -f4)

if [ -n "$WEBHOOK" ]; then
    MSG="📝 策略执行已更新

策略：${STRATEGY_NAME}
日期：${DATE} ${TIME}
动作：${ACTION}

💡 查看详细记录：
${STRATEGY_FILE/#$WORKSPACE/~/.openclaw/workspace}"

    /usr/bin/curl -s -X POST "$WEBHOOK" \
        -H "Content-Type: application/json" \
        -d "{\"msg_type\":\"text\",\"content\":{\"text\":\"$MSG\"}}" \
        > /dev/null 2>&1
fi

echo "✅ 策略更新完成"
