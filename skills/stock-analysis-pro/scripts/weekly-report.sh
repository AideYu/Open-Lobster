#!/bin/bash
# weekly-report.sh - 投资周报自动生成（优化版）
# 优化点：用Python3一次性读取JSON，避免多次grep

WORKSPACE="$HOME/.openclaw/workspace"
STOCKS_DIR="$WORKSPACE/stocks/NIO"
ANALYSIS_DIR="$STOCKS_DIR/analysis"
REVIEWS_DIR="$STOCKS_DIR/reviews"
DATA_FILE="$WORKSPACE/skills/stock-analysis-pro/shared-data/holdings.json"
LOG_FILE="$WORKSPACE/skills/stock-analysis-pro/logs/weekly-report.log"

mkdir -p "$REVIEWS_DIR" "$(dirname "$LOG_FILE")"

# 日期
DATE=$(date +"%Y-%m-%d")
TIME=$(date +"%H:%M")
YEAR=$(date +"%Y")
WEEK=$(date +"%U")
WEEK_START=$(date -v-sun -v-6d +"%m/%d" 2>/dev/null || echo "03/03")
WEEK_END=$(date +"%m/%d")

echo "[${DATE}T${TIME}] 开始生成周报..." >> "$LOG_FILE"

# ========== 一次性读取所有数据（优化） ==========
if [ -f "$DATA_FILE" ]; then
    # 用Python3一次性读取所有字段
    DATA=$(python3 -c "
import json,sys
try:
    with open('$DATA_FILE') as f:
        d=json.load(f)
    h=d['holdings'][0]
    p=d['portfolio']
    print(f\"{p['total_assets']}|{p['unrealized_pnl']}|{h['current_price']}|{h['shares']}\")
except:
    print('100000.00|0.00|5.00|1000')  # 示例数据
")
    IFS='|' read -r TOTAL_ASSETS UNREALIZED_PNL CURRENT_PRICE SHARES <<< "$DATA"
else
    TOTAL_ASSETS="100000.00"
    UNREALIZED_PNL="0.00"
    CURRENT_PRICE="5.00"
    SHARES="1000"
fi

MARKET_VALUE=$(echo "scale=2; $SHARES * $CURRENT_PRICE" | bc)

# 生成周报（使用cat << EOF减少echo调用）
REPORT_FILE="$REVIEWS_DIR/周报-${YEAR}-W${WEEK}.md"

cat > "$REPORT_FILE" << EOF
# 投资周报 - ${YEAR}年第${WEEK}周 (${WEEK_START}-${WEEK_END})

_生成时间：${DATE} ${TIME}_

---

## 📊 本周概览

| 指标 | 数值 |
|------|------|
| 总资产 | ${TOTAL_ASSETS} USD |
| 未实现盈亏 | ${UNREALIZED_PNL} USD |
| NIO持仓 | ${SHARES}股 @ ${CURRENT_PRICE} USD |
| 市值 | ${MARKET_VALUE} USD |

---

## 📈 本周分析报告

EOF

# 追加分析报告列表
ls -1 "$ANALYSIS_DIR"/*.md 2>/dev/null | xargs -n1 basename -s .md | sed 's/^/- /' >> "$REPORT_FILE"

# 追加剩余内容
cat >> "$REPORT_FILE" << EOF

---

## 💰 持仓情况

### 正股
- 持仓：${SHARES}股 @ ${CURRENT_PRICE} USD
- 市值：${MARKET_VALUE} USD
- 成本价：4.88 USD
- 盈亏：${UNREALIZED_PNL} USD

### 期权持仓
- PUT 7.0 (5/16)：-70张
- CALL 5.0 (5/16)：10张
- CALL 7.0 (8/21)：10张
- CALL 7.0 (12/17)：10张

---

## 🎯 策略回顾

| 策略 | 状态 | 备注 |
|------|------|------|
| Covered Call | 计划中 | 等待IV高点建仓 |
| PUT风险管理 | 监控中 | 5月16日到期关注 |

---

## 📅 下周计划

- [ ] 3月10日蔚来Q4财报
- [ ] 根据财报结果调整策略
- [ ] 监控IV变化，适时建仓Covered Call

---

_周报由系统自动生成_
EOF

echo "[${DATE}T${TIME}] 周报已生成" >> "$LOG_FILE"

# 发送飞书通知
WEBHOOK=$(grep '"feishu_webhook"' "$WORKSPACE/skills/iv-monitor/config.json" 2>/dev/null | cut -d'"' -f4)
if [ -n "$WEBHOOK" ]; then
    MSG="📊 投资周报已生成

周期：${YEAR}年第${WEEK}周
总资产：${TOTAL_ASSETS} USD
盈亏：${UNREALIZED_PNL} USD

📄 stocks/NIO/reviews/周报-${YEAR}-W${WEEK}.md"
    
    curl -s -X POST "$WEBHOOK" -H "Content-Type: application/json" \
        -d "{\"msg_type\":\"text\",\"content\":{\"text\":\"$MSG\"}}" > /dev/null 2>&1
fi

cat <<EOF
✅ 周报生成完成: $REPORT_FILE

## 本周概览
- 总资产：${TOTAL_ASSETS} USD
- 未实现盈亏：${UNREALIZED_PNL} USD
- NIO持仓：${SHARES}股 @ ${CURRENT_PRICE} USD
- 市值：${MARKET_VALUE} USD

## 持仓情况
- 正股：${SHARES}股，成本价 ${COST_BASIS} USD，盈亏 ${HOLDING_PNL} USD
- 期权持仓：
${OPTIONS_MARKDOWN}

## 策略回顾
- Covered Call：等待 IV 高点建仓
- PUT 风险管理：${PUT_RISK_NOTE}

## 下周计划
${NEXT_PLAN_MARKDOWN}
EOF
