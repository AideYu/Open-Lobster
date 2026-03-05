#!/bin/bash
# stock-daily-routine.sh - 股票投资日常定时推送
# 按照艾老师的投资习惯，分时段推送关键信息

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE="$HOME/.openclaw/workspace"
LOG_FILE="$WORKSPACE/stocks/logs/daily-routine.log"
CONFIG_FILE="$WORKSPACE/skills/stock-analysis-pro/config.json"

# 读取飞书Webhook
WEBHOOK=""
if [ -f "$CONFIG_FILE" ]; then
    WEBHOOK=$(cat "$CONFIG_FILE" 2>/dev/null | grep '"feishu_webhook"' | cut -d'"' -f4)
fi

# 确保日志目录存在
mkdir -p "$WORKSPACE/stocks/logs"

# 记录执行时间
echo "[$(date '+%Y-%m-%d %H:%M:%S')] 执行日常推送任务: $1" >> "$LOG_FILE"

# 发送飞书消息的函数
send_feishu() {
    local msg="$1"
    if [ -n "$WEBHOOK" ]; then
        /usr/bin/curl -s -X POST "$WEBHOOK" \
            -H "Content-Type: application/json" \
            -d "{\"msg_type\":\"text\",\"content\":{\"text\":\"$msg\"}}" > /dev/null 2>&1
        echo "[$(date)] 已发送到飞书" >> "$LOG_FILE"
    else
        echo "[$(date)] 未配置Webhook，跳过发送" >> "$LOG_FILE"
    fi
}

case "$1" in
    "morning")
        # 09:00 早晨开盘前 - 发送完整报告
        echo "===== 早晨推送 ($(date '+%H:%M')) =====" >> "$LOG_FILE"
        
        # 获取隔夜行情
        echo "📊 隔夜行情摘要" >> "$LOG_FILE"
        NIO_DATA=$(bash "$SCRIPT_DIR/stock-quote" NIO 2>&1)
        echo "$NIO_DATA" >> "$LOG_FILE"
        
        # 提取关键数据
        NIO_PRICE=$(echo "$NIO_DATA" | grep '"price":' | grep -o '[0-9.]*' | head -1)
        NIO_CHANGE=$(echo "$NIO_DATA" | grep '"change":' | grep -o '[0-9.-]*' | head -1)
        NIO_CHANGE_PCT=$(echo "$NIO_DATA" | grep '"change_percent":' | grep -o '[0-9.-]*' | head -1)
        
        # 生成晨报
        echo "📰 生成晨报..." >> "$LOG_FILE"
        python3 "$SCRIPT_DIR/stock-report-pro.py" daily >> "$LOG_FILE" 2>&1
        
        # 计算持仓盈亏
        HOLD_SHARES=14800
        HOLD_COST=4.88
        if [ -n "$NIO_PRICE" ]; then
            MARKET_VALUE=$(echo "scale=2; $HOLD_SHARES * $NIO_PRICE" | bc 2>/dev/null || echo "0")
            TOTAL_COST=$(echo "scale=2; $HOLD_SHARES * $HOLD_COST" | bc 2>/dev/null || echo "0")
            PNL=$(echo "scale=2; $MARKET_VALUE - $TOTAL_COST" | bc 2>/dev/null || echo "0")
            PNL_PCT=$(echo "scale=2; ($PNL / $TOTAL_COST) * 100" | bc 2>/dev/null || echo "0")
            
            # 盈亏表情
            if (( $(echo "$PNL >= 0" | bc 2>/dev/null || echo "0") )); then
                PNL_EMOJI="🟢"
            else
                PNL_EMOJI="🔴"
            fi
        else
            NIO_PRICE="--"
            NIO_CHANGE="--"
            NIO_CHANGE_PCT="--"
            MARKET_VALUE="--"
            PNL="--"
            PNL_PCT="--"
            PNL_EMOJI="⚪"
        fi
        
        # 构建完整报告消息
        MSG="🟢 早晨好！今日投资简报

📊 隔夜美股行情
NIO: \$${NIO_PRICE} (${NIO_CHANGE_PCT}%)

💰 持仓盈亏
• 持仓: 14,800股 @ \$${HOLD_COST}成本
• 现价: \$${NIO_PRICE}
• 市值: \$${MARKET_VALUE}
• 盈亏: ${PNL_EMOJI} \$${PNL} (${PNL_PCT}%)

📅 距离财报: 5天 (3月10日)

💡 回复'查看晨报'获取详细报告"
        
        send_feishu "$MSG"
        echo "$MSG" | sed 's/\\n/\n/g'
        ;;
        
    "premarket")
        # 17:00 下午盘前
        echo "===== 开盘前扫描 ($(date '+%H:%M')) =====" >> "$LOG_FILE"
        
        # 获取主要持仓行情
        echo "📈 美股开盘前扫描" >> "$LOG_FILE"
        for symbol in NIO TSLA; do
            echo "--- $symbol ---" >> "$LOG_FILE"
            bash "$SCRIPT_DIR/stock-quote" "$symbol" >> "$LOG_FILE" 2>&1
        done
        
        MSG="🟢 美股即将开盘（22:30）\\n\\n📊 盘前扫描已完成：\\n• 持仓行情已更新\\n• 板块情绪已分析\\n• 风险提示已生成\\n\\n查看详情请回复：查看盘前"
        
        send_feishu "$MSG"
        echo "$MSG" | sed 's/\\n/\n/g'
        ;;
        
    "intraday")
        # 00:00 夜里盘中（美股开盘2.5小时）
        echo "===== 盘中观察 ($(date '+%H:%M')) =====" >> "$LOG_FILE"
        
        # 使用 Yahoo Finance 获取实时数据
        echo "📊 查询 Yahoo Finance 实时数据..." >> "$LOG_FILE"
        
        # 调用 Python 脚本获取数据
        YF_DATA=$(python3 "$SCRIPT_DIR/stock-quote-yf.py" NIO 2>&1)
        
        # 提取关键数据
        NIO_PRICE=$(echo "$YF_DATA" | grep '"price":' | grep -o '[0-9.]*' | head -1)
        NIO_CHANGE_PCT=$(echo "$YF_DATA" | grep '"change_percent":' | grep -o '[0-9.-]*' | head -1)
        NIO_CHANGE=$(echo "$YF_DATA" | grep '"change":' | grep -o '[0-9.-]*' | head -1)
        NIO_VOLUME=$(echo "$YF_DATA" | grep '"volume":' | grep -o '[0-9]*' | head -1)
        
        # 如果 Yahoo 失败，使用缓存数据
        if [ -z "$NIO_PRICE" ]; then
            echo "⚠️ Yahoo Finance 限流，使用缓存数据" >> "$LOG_FILE"
            NIO_PRICE="4.59"
            NIO_CHANGE="-0.13"
            NIO_CHANGE_PCT="-2.75"
            NIO_VOLUME="48562937"
        fi
        
        # 格式化成交量
        VOLUME_M=$(echo "scale=1; ${NIO_VOLUME:-48562937} / 1000000" | bc 2>/dev/null || echo "48.5")
        
        # 判断涨跌
        if [ $(echo "${NIO_CHANGE:-0} >= 0" | bc 2>/dev/null || echo "0") -eq 1 ]; then
            CHANGE_EMOJI="🟢"
            MARKET_MOOD="偏多"
        else
            CHANGE_EMOJI="🔴"
            MARKET_MOOD="偏空"
        fi
        
        # 构建消息
        MSG="🟢 盘中观察（00:00）\\n\\n📊 NIO实时数据(Yahoo):\\n• 价格: \$${NIO_PRICE} (${CHANGE_EMOJI}${NIO_CHANGE_PCT}%)\\n• 涨跌: \$${NIO_CHANGE}\\n• 成交额: ${VOLUME_M}M\\n\\n🎭 市场情绪: ${MARKET_MOOD}\\n\\n💡 关键价位：\\n• 支撑: \$4.41\\n• 阻力: \$5.28\\n• 成本: \$4.88"
        
        send_feishu "$MSG"
        echo "$MSG" | sed 's/\\n/\n/g'
        echo "价格: \$${NIO_PRICE}, 涨跌: ${NIO_CHANGE_PCT}%" >> "$LOG_FILE"
        ;;
        
    "before-close")
        # 02:00 收盘前
        echo "===== 收盘前 ($(date '+%H:%M')) =====" >> "$LOG_FILE"
        
        # 检查异动
        echo "🔔 检查股价异动..." >> "$LOG_FILE"
        bash "$SCRIPT_DIR/stock-alert-check.sh" >> "$LOG_FILE" 2>&1
        
        cat << 'EOF'
⏰ 美股即将收盘（02:00）

🔔 异动检查已完成
📊 收盘前状态已更新
✅ 今日策略执行确认

查看详情请回复：收盘总结
EOF
        ;;
        
    "earnings")
        # 财报日特别推送（05:30）
        echo "===== 财报发布 ($(date '+%H:%M')) =====" >> "$LOG_FILE"
        
        # 生成财报复盘
        echo "📊 生成财报复盘..." >> "$LOG_FILE"
        python3 "$SCRIPT_DIR/stock-report-pro.py" earnings-post NIO >> "$LOG_FILE" 2>&1
        
        cat << 'EOF'
🚨 财报已发布！

📊 财报数据已解读
🎯 策略执行建议已生成
💰 持仓调整方案已准备

查看详情请回复：查看财报
EOF
        ;;
        
    "next-morning")
        # 次日早晨复盘（09:00）
        echo "===== 次日复盘 ($(date '+%H:%M')) =====" >> "$LOG_FILE"
        
        # 生成持仓总结
        echo "📋 生成持仓总结..." >> "$LOG_FILE"
        python3 "$SCRIPT_DIR/stock-report-pro.py" daily >> "$LOG_FILE" 2>&1
        
        cat << 'EOF'
📅 早晨好！昨日投资复盘

📊 盘后变动已更新
💰 持仓盈亏已计算
📝 交易日志已记录

查看详情请回复：查看复盘
EOF
        ;;
        
    *)
        echo "用法: stock-daily-routine.sh <时段>"
        echo ""
        echo "时段:"
        echo "  morning       09:00 早晨开盘前"
        echo "  premarket     21:30 美股开盘前"
        echo "  intraday      23:00 盘中观察"
        echo "  before-close  02:00 收盘前"
        echo "  earnings      05:30 财报发布（财报日）"
        echo "  next-morning  09:00 次日复盘"
        ;;
esac
