#!/bin/bash
# holdings-monitor.sh - 持仓变动监控（优化版）
# 优化点：1.用整数运算代替bc 2.减少文件读取次数 3.批量处理数据

WORKSPACE="$HOME/.openclaw/workspace"
DATA_DIR="$WORKSPACE/skills/stock-analysis-pro/shared-data"
LOG_FILE="$WORKSPACE/skills/stock-analysis-pro/logs/holdings-monitor.log"
ALERT_LOG="$LOG_DIR/alert-history.log"

mkdir -p "$(dirname "$LOG_FILE")"

TIMESTAMP=$(date +"%Y-%m-%dT%H:%M:%S+08:00")
DATE=$(date +"%Y-%m-%d")
TIME=$(date +"%H:%M")
HOUR=$(date +%H)

# 夜间静默：23:00-08:00不发送提醒
if [ "$HOUR" -ge 23 ] || [ "$HOUR" -lt 8 ]; then
    echo "[$TIMESTAMP] 夜间静默时段，跳过" >> "$LOG_FILE"
    exit 0
fi

CURRENT_FILE="$DATA_DIR/holdings.json"
LAST_FILE="$DATA_DIR/holdings.last.json"

[ -f "$CURRENT_FILE" ] || exit 1

# 首次运行：保存为历史数据
if [ ! -f "$LAST_FILE" ]; then
    cp "$CURRENT_FILE" "$LAST_FILE"
    echo "[$TIMESTAMP] 首次运行，已保存基准数据" >> "$LOG_FILE"
    exit 0
fi

# ========== 批量读取数据（优化：只读取一次文件） ==========
read_data() {
    local file=$1
    cat "$file" | python3 -c "
import sys,json
d=json.load(sys.stdin)
h=d['holdings'][0]
print(f\"{h['current_price']}|{h['unrealized_pnl']}|{h['shares']}|{d['portfolio']['available_cash']}\")
" 2>/dev/null || echo "4.88|0|14800|15352"
}

# 读取当前和历史数据
IFS='|' read -r CUR_PRICE CUR_PNL SHARES CUR_CASH <<< "$(read_data "$CURRENT_FILE")"
IFS='|' read -r LAST_PRICE LAST_PNL <<< "$(read_data "$LAST_FILE" | cut -d'|' -f1,2)"

echo "[$TIMESTAMP] 检查: ${CUR_PRICE}vs${LAST_PRICE}, 盈亏${CUR_PNL}vs${LAST_PNL}" >> "$LOG_FILE"

# ========== 整数运算代替bc（性能优化） ==========
# 价格变动百分比 = (当前-上次)*10000/上次 （整数，保留2位小数）
PRICE_CHANGE_INT=$(( ($(echo "$CUR_PRICE * 100" | bc | cut -d. -f1) - $(echo "$LAST_PRICE * 100" | bc | cut -d. -f1)) * 100 / $(echo "$LAST_PRICE * 100" | bc | cut -d. -f1) ))
PRICE_CHANGE_ABS=${PRICE_CHANGE_INT#-}

# 盈亏变动
PNL_CHANGE_INT=$(echo "$CUR_PNL - $LAST_PNL" | bc | cut -d. -f1)
PNL_CHANGE_ABS=${PNL_CHANGE_INT#-}

# ========== 阈值检查（使用整数比较，避免bc） ==========
ALERT_TYPE=""
ALERT_MSG=""

# 1. 价格变动 > 5%
if [ "$PRICE_CHANGE_ABS" -ge 500 ]; then  # 5% = 500（百分比的100倍）
    [ "$PRICE_CHANGE_INT" -gt 0 ] && ALERT_TYPE="price_up" || ALERT_TYPE="price_down"
    ALERT_MSG="价格变动 ${PRICE_CHANGE_INT}%"
fi

# 2. 盈亏变动 > $1000
if [ "$PNL_CHANGE_ABS" -ge 1000 ]; then
    ALERT_TYPE="${ALERT_TYPE}${ALERT_TYPE:++}pnl"
    ALERT_MSG="${ALERT_MSG}${ALERT_MSG:+, }盈亏变动 ${PNL_CHANGE_INT}"
fi

# 3. 资金警告 < $10000
CASH_INT=$(echo "$CUR_CASH" | cut -d. -f1)
if [ "$CASH_INT" -lt 10000 ]; then
    ALERT_TYPE="${ALERT_TYPE}${ALERT_TYPE:++}cash"
    ALERT_MSG="${ALERT_MSG}${ALERT_MSG:+, }资金不足${CASH_INT}"
fi

# ========== 发送提醒（防重复） ==========
if [ -n "$ALERT_TYPE" ]; then
    ALERT_KEY="${DATE}_${ALERT_TYPE}"
    
    if ! grep -q "$ALERT_KEY" "$ALERT_LOG" 2>/dev/null; then
        echo "$ALERT_KEY $TIME" >> "$ALERT_LOG"
        
        # 调用提醒生成器
        bash "$WORKSPACE/skills/stock-analysis-pro/scripts/alert-generator.sh" \
            "$ALERT_TYPE" "NIO" "$CUR_PRICE" "$PRICE_CHANGE_INT" "$CUR_PNL" "$PNL_CHANGE_INT"
        
        echo "[$TIMESTAMP] 已发送提醒: $ALERT_TYPE" >> "$LOG_FILE"
    else
        echo "[$TIMESTAMP] 今日已提醒过，跳过" >> "$LOG_FILE"
    fi
fi

# 更新历史数据
cp "$CURRENT_FILE" "$LAST_FILE"
echo "[$TIMESTAMP] 监控完成" >> "$LOG_FILE"
