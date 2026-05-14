#!/bin/bash
# stock-alert-check.sh - 股票异动检查和推送准备

# 配置
SYMBOLS=("NIO" "TSLA")
ALERT_THRESHOLD=5.0  # 涨跌超过5%时提醒
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE_DIR="$HOME/.openclaw/workspace/stocks/市场数据/alerts"

mkdir -p "$CACHE_DIR"

echo "🔍 检查股票异动..."
echo "时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

ALERT_MESSAGES=()

for SYMBOL in "${SYMBOLS[@]}"; do
    echo "检查 $SYMBOL..."
    
    # 获取实时行情
    RESPONSE=$(curl -s "https://www.alphavantage.co/query?function=GLOBAL_QUOTE&symbol=${SYMBOL}&apikey=${ALPHAVANTAGE_API_KEY:-demo}" \
        --insecure 2>/dev/null)
    
    # 解析数据
    PRICE=$(echo "$RESPONSE" | grep -o '"05. price": "[^"]*"' | cut -d'"' -f4)
    CHANGE_PCT=$(echo "$RESPONSE" | grep -o '"10. change percent": "[^"]*"' | cut -d'"' -f4 | tr -d '%')
    
    if [ -z "$PRICE" ] || [ -z "$CHANGE_PCT" ]; then
        echo "  ⚠️  无法获取 $SYMBOL 数据"
        continue
    fi
    
    # 检查是否超过阈值
    CHANGE_ABS=$(echo "$CHANGE_PCT" | tr -d '-' | awk '{printf "%.2f", $1}')
    
    if (( $(echo "$CHANGE_ABS >= $ALERT_THRESHOLD" | bc -l) )); then
        DIRECTION="上涨"
        if (( $(echo "$CHANGE_PCT < 0" | bc -l) )); then
            DIRECTION="下跌"
        fi
        
        ALERT_MSG="🚨 **${SYMBOL} 股价异动** ${DIRECTION} ${CHANGE_ABS}%
当前价格: $${PRICE}
时间: $(date '+%H:%M')"
        
        ALERT_MESSAGES+=("$ALERT_MSG")
        echo "  🚨 发现异动: ${DIRECTION} ${CHANGE_ABS}%"
    else
        echo "  ✅ 正常波动: ${CHANGE_PCT}%"
    fi
done

echo ""

# 输出所有提醒
if [ ${#ALERT_MESSAGES[@]} -gt 0 ]; then
    echo "📱 发现 ${#ALERT_MESSAGES[@]} 条异动提醒:"
    echo ""
    for msg in "${ALERT_MESSAGES[@]}"; do
        echo "================================"
        echo "$msg"
        echo "================================"
        echo ""
    done
    
    # 保存到文件，供后续手动发送
    ALERT_FILE="$CACHE_DIR/alert-$(date +%Y%m%d-%H%M%S).txt"
    printf '%s\n\n' "${ALERT_MESSAGES[@]}" > "$ALERT_FILE"
    echo "💾 提醒已保存到: $ALERT_FILE"
    echo ""
    echo "💡 在飞书对话中发送: '推送股票提醒' 即可查看并发送"
else
    echo "✅ 未发现异常波动"
fi
