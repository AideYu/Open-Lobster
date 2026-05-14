#!/bin/bash
# stock-daily-routine-full.sh - 完整持仓推送（正股+期权）

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE="$HOME/.openclaw/workspace"

# 获取正股行情
NIO_PRICE=$(bash "$SCRIPT_DIR/stock-quote" NIO 2>/dev/null | grep "价格:" | awk -F': ' '{print $2}' | tr -d '$' | head -1)
NIO_PRICE=${NIO_PRICE:-4.59}

# 持仓数据
STOCK_COST=4.88
STOCK_QTY=14800

case "$1" in
    "morning")
        cat <>/dev/null
        echo ""
        echo "📊 期权持仓明细："
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        
        # PUT 7.0 卖出 -70张 (卖PUT收权利金，价格上涨会亏)
        PUT_ENTRY="1.85"
        PUT_CURRENT="2.59"
        PUT_QTY=70
        PUT_PNL=$(echo "($PUT_ENTRY - $PUT_CURRENT) * $PUT_QTY * 100" | bc)
        echo "🔴 PUT 7.0 (5月) 卖出 -${PUT_QTY}张"
        echo "   成本: \$$PUT_ENTRY | 现价: \$$PUT_CURRENT"
        if (( $(echo "$PUT_PNL < 0" | bc -l) )); then
            PUT_PNL_ABS=$(echo "$PUT_PNL * -1" | bc)
            echo "   浮亏: \$$PUT_PNL_ABS 🔴"
        else
            echo "   浮盈: \$$PUT_PNL 🟢"
        fi
        
        # CALL 5.0 买入 10张
        C5_ENTRY="1.01"
        C5_CURRENT="0.40"
        C5_QTY=10
        C5_PNL=$(echo "($C5_CURRENT - $C5_ENTRY) * $C5_QTY * 100" | bc)
        echo ""
        echo "🟢 CALL 5.0 (5月) 买入 ${C5_QTY}张"
        echo "   成本: \$$C5_ENTRY | 现价: \$$C5_CURRENT"
        if (( $(echo "$C5_PNL < 0" | bc -l) )); then
            C5_PNL_ABS=$(echo "$C5_PNL * -1" | bc)
            echo "   浮亏: \$$C5_PNL_ABS 🔴"
        else
            echo "   浮盈: \$$C5_PNL 🟢"
        fi
        
        # CALL 7.0 (5月) 买入 10张
        C7_ENTRY="0.58"
        C7_CURRENT="0.17"
        C7_QTY=10
        C7_PNL=$(echo "($C7_CURRENT - $C7_ENTRY) * $C7_QTY * 100" | bc)
        echo ""
        echo "🟢 CALL 7.0 (5月) 买入 ${C7_QTY}张"
        echo "   成本: \$$C7_ENTRY | 现价: \$$C7_CURRENT"
        if (( $(echo "$C7_PNL < 0" | bc -l) )); then
            C7_PNL_ABS=$(echo "$C7_PNL * -1" | bc)
            echo "   浮亏: \$$C7_PNL_ABS 🔴"
        else
            echo "   浮盈: \$$C7_PNL 🟢"
        fi
        
        # CALL 7.0 LEAP 买入 10张
        LEAP_ENTRY="1.46"
        LEAP_CURRENT="1.22"
        LEAP_QTY=10
        LEAP_PNL=$(echo "($LEAP_CURRENT - $LEAP_ENTRY) * $LEAP_QTY * 100" | bc)
        echo ""
        echo "🟢 CALL 7.0 LEAP (12/27) 买入 ${LEAP_QTY}张"
        echo "   成本: \$$LEAP_ENTRY | 现价: \$$LEAP_CURRENT"
        if (( $(echo "$LEAP_PNL < 0" | bc -l) )); then
            LEAP_PNL_ABS=$(echo "$LEAP_PNL * -1" | bc)
            echo "   浮亏: \$$LEAP_PNL_ABS 🔴"
        else
            echo "   浮盈: \$$LEAP_PNL 🟢"
        fi
        
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        
        # 计算总盈亏
        STOCK_PNL=$(echo "($NIO_PRICE - $STOCK_COST) * $STOCK_QTY" | bc)
        TOTAL_OPTION_PNL=$(echo "$PUT_PNL + $C5_PNL + $C7_PNL + $LEAP_PNL" | bc)
        TOTAL_PNL=$(echo "$STOCK_PNL + $TOTAL_OPTION_PNL" | bc)
        
        # 计算绝对值
        if (( $(echo "$STOCK_PNL < 0" | bc -l) )); then
            STOCK_PNL_ABS=$(echo "$STOCK_PNL * -1" | bc)
        else
            STOCK_PNL_ABS=$STOCK_PNL
        fi
        
        if (( $(echo "$TOTAL_OPTION_PNL < 0" | bc -l) )); then
            OPT_PNL_ABS=$(echo "$TOTAL_OPTION_PNL * -1" | bc)
        else
            OPT_PNL_ABS=$TOTAL_OPTION_PNL
        fi
        
        if (( $(echo "$TOTAL_PNL < 0" | bc -l) )); then
            TOTAL_PNL_ABS=$(echo "$TOTAL_PNL * -1" | bc)
        else
            TOTAL_PNL_ABS=$TOTAL_PNL
        fi
        
        echo ""
        echo "💰 总盈亏汇总："
        if (( $(echo "$STOCK_PNL < 0" | bc -l) )); then
            echo "   正股浮亏: \$$STOCK_PNL_ABS 🔴"
        else
            echo "   正股浮盈: \$$STOCK_PNL_ABS 🟢"
        fi
        
        if (( $(echo "$TOTAL_OPTION_PNL < 0" | bc -l) )); then
            echo "   期权浮亏: \$$OPT_PNL_ABS 🔴"
        else
            echo "   期权浮盈: \$$OPT_PNL_ABS 🟢"
        fi
        
        if (( $(echo "$TOTAL_PNL < 0" | bc -l) )); then
            echo "   合计浮亏: \$$TOTAL_PNL_ABS 🔴"
        else
            echo "   合计浮盈: \$$TOTAL_PNL_ABS 🟢"
        fi
        
        echo ""
        echo "⏰ 今日关注："
        echo "   • 财报日: 3月10日（还有6天）"
        echo "   • 策略: 财报后平仓PUT+减仓CALL"
        ;;
        
    "premarket")
        cat <>/dev/null
        echo ""
        echo "📊 期权持仓状态（盘前）："
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "🔴 PUT 7.0 (5月) 卖出 -70张"
        echo "   状态: 深度实值，高风险敞口"
        echo "   建议: 财报后找机会平仓"
        echo ""
        echo "🟡 CALL 5.0 (5月) 买入 10张"
        echo "   状态: 虚值，时间价值流失中"
        echo "   建议: 财报后若未实值，尽快止损"
        echo ""
        echo "🟡 CALL 7.0 (5月) 买入 10张"
        echo "   状态: 深度虚值，归零风险高"
        echo "   建议: 财报后无论涨跌都平仓"
        echo ""
        echo "🟢 CALL 7.0 LEAP (12/27) 买入 10张"
        echo "   状态: 长期持有，时间充裕"
        echo "   建议: 继续持有，不平仓"
        ;;
        
    "intraday")
        cat <>/dev/null
        echo ""
        echo "📊 期权状态监控（盘中）："
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        
        # 根据当前股价计算期权状态
        NIO_NUM=$(echo "$NIO_PRICE >= 5.0" | bc)
        
        if [ "$NIO_NUM" -eq 1 ]; then
            PUT_STATUS="虚值程度减轻 ⚠️"
            CALL5_STATUS="接近实值 ✅"
        else
            PUT_STATUS="深度实值 🔴"
            CALL5_STATUS="虚值 ❌"
        fi
        
        echo "PUT 7.0: $PUT_STATUS"
        echo "CALL 5.0: $CALL5_STATUS"
        echo "CALL 7.0(5月): 深度虚值，归零倒计时 ⏰"
        echo "CALL 7.0(LEAP): 时间价值充足，可持有 🟢"
        ;;
        
    *)
        echo "用法: $0 <时段>"
        echo "  morning     09:00 早晨复盘"
        echo "  premarket   17:00 下午盘前"
        echo "  intraday    00:00 夜里盘中"
        ;;
esac
