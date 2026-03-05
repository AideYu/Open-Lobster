#!/bin/bash
# iv-trigger-handler.sh - IV异常触发处理器
# 监听触发目录，自动生成并发送分析报告

WORKSPACE="$HOME/.openclaw/workspace"
TRIGGER_DIR="$WORKSPACE/skills/iv-monitor/triggers"
LOG_FILE="$WORKSPACE/skills/iv-monitor/logs/trigger-handler.log"
ARCHIVE_DIR="$WORKSPACE/stocks/NIO/analysis"

mkdir -p "$(dirname "$LOG_FILE")" "$ARCHIVE_DIR"

TIMESTAMP=$(date +"%Y-%m-%dT%H:%M:%S+08:00")
DATE=$(date +"%Y-%m-%d")
TIME=$(date +"%H:%M")

echo "[$TIMESTAMP] 触发处理器启动..." >> "$LOG_FILE"

# 检查是否有触发文件
if [ ! -d "$TRIGGER_DIR" ]; then
    echo "[$TIMESTAMP] 触发目录不存在: $TRIGGER_DIR" >> "$LOG_FILE"
    exit 0
fi

# 处理所有触发文件
for trigger_file in "$TRIGGER_DIR"/iv-anomaly-*.json; do
    # 如果没有匹配的文件，退出
    [ -e "$trigger_file" ] || continue
    
    echo "[$TIMESTAMP] 发现触发文件: $(basename "$trigger_file")" >> "$LOG_FILE"
    
    # 解析触发数据
    STOCK=$(cat "$trigger_file" | grep '"stock"' | cut -d'"' -f4)
    IV_VALUE=$(cat "$trigger_file" | grep '"iv_value"' | grep -o '[0-9]*' | head -1)
    REASON=$(cat "$trigger_file" | grep '"trigger_reason"' | cut -d'"' -f4)
    PRICE=$(cat "$trigger_file" | grep '"price"' | cut -d'"' -f4)
    
    echo "[$TIMESTAMP] 处理: $STOCK, IV=$IV_VALUE%, 原因: $REASON" >> "$LOG_FILE"
    
    # 生成分析报告
    REPORT_FILE="$ARCHIVE_DIR/${DATE}-IV异常分析.md"
    
    # 使用printf避免转义问题
    printf '%s\n' "# IV异常分析报告 - ${DATE} ${TIME}" > "$REPORT_FILE"
    printf '%s\n' "" >> "$REPORT_FILE"
    printf '%s\n' "_触发来源：IV监控自动检测_" >> "$REPORT_FILE"
    printf '%s\n' "_触发原因：${REASON}_" >> "$REPORT_FILE"
    printf '%s\n' "" >> "$REPORT_FILE"
    printf '%s\n' "---" >> "$REPORT_FILE"
    printf '%s\n' "" >> "$REPORT_FILE"
    printf '%s\n' "## 📊 当前状态" >> "$REPORT_FILE"
    printf '%s\n' "" >> "$REPORT_FILE"
    printf '%s\n' "| 指标 | 数值 |" >> "$REPORT_FILE"
    printf '%s\n' "|------|------|" >> "$REPORT_FILE"
    printf '%s\n' "| 股票 | NIO |" >> "$REPORT_FILE"
    printf '%s\n' "| 当前价格 | ${PRICE} USD |" >> "$REPORT_FILE"
    printf '%s\n' "| 期权IV | ${IV_VALUE}% |" >> "$REPORT_FILE"
    printf '%s\n' "| IV状态 | 异常 |" >> "$REPORT_FILE"
    printf '%s\n' "" >> "$REPORT_FILE"
    printf '%s\n' "---" >> "$REPORT_FILE"
    printf '%s\n' "" >> "$REPORT_FILE"
    printf '%s\n' "## 🎯 策略建议" >> "$REPORT_FILE"
    printf '%s\n' "" >> "$REPORT_FILE"

    # 根据IV高低给出不同建议
    if [ "$IV_VALUE" -ge 90 ]; then
        printf '%s\n' "### IV过高（${IV_VALUE}%）- 积极卖出时机" >> "$REPORT_FILE"
        printf '%s\n' "" >> "$REPORT_FILE"
        printf '%s\n' "**操作建议：**" >> "$REPORT_FILE"
        printf '%s\n' "1. **立即启动Covered Call**" >> "$REPORT_FILE"
        printf '%s\n' "   - 卖出CALL 行权价5.5-6.0 / 下月到期" >> "$REPORT_FILE"
        printf '%s\n' "   - 数量：40张（覆盖4,000股）" >> "$REPORT_FILE"
        printf '%s\n' "   - 预期权利金：0.50-0.60 USD/张" >> "$REPORT_FILE"
        printf '%s\n' "" >> "$REPORT_FILE"
        printf '%s\n' "2. **PUT风险管理**" >> "$REPORT_FILE"
        printf '%s\n' "   - 暂不平仓，等待财报后" >> "$REPORT_FILE"
        printf '%s\n' "   - 若股价上涨至5.5+，考虑买回部分PUT" >> "$REPORT_FILE"
        printf '%s\n' "" >> "$REPORT_FILE"
        printf '%s\n' "3. **建仓时机**" >> "$REPORT_FILE"
        printf '%s\n' "   - ✅ 当前IV ${IV_VALUE}%，权利金丰厚" >> "$REPORT_FILE"
        printf '%s\n' "   - 建议在今天收盘前完成建仓" >> "$REPORT_FILE"
        printf '%s\n' "" >> "$REPORT_FILE"
        printf '%s\n' "**风险提示：**" >> "$REPORT_FILE"
        printf '%s\n' "- 财报临近（3月10日），股价可能剧烈波动" >> "$REPORT_FILE"
        printf '%s\n' "- 做好被行权的心理准备" >> "$REPORT_FILE"
    else
        printf '%s\n' "### IV过低（${IV_VALUE}%）- 暂缓卖出" >> "$REPORT_FILE"
        printf '%s\n' "" >> "$REPORT_FILE"
        printf '%s\n' "**操作建议：**" >> "$REPORT_FILE"
        printf '%s\n' "1. **暂缓Covered Call**" >> "$REPORT_FILE"
        printf '%s\n' "   - IV ${IV_VALUE}%，权利金收益较低" >> "$REPORT_FILE"
        printf '%s\n' "   - 等待IV回升至60%以上再建仓" >> "$REPORT_FILE"
        printf '%s\n' "" >> "$REPORT_FILE"
        printf '%s\n' "2. **关注催化剂**" >> "$REPORT_FILE"
        printf '%s\n' "   - 等待财报、政策等事件驱动IV上升" >> "$REPORT_FILE"
        printf '%s\n' "   - 监控IV变化，及时捕捉机会" >> "$REPORT_FILE"
        printf '%s\n' "" >> "$REPORT_FILE"
        printf '%s\n' "3. **替代策略**" >> "$REPORT_FILE"
        printf '%s\n' "   - 考虑卖出更高行权价（6.5+）的CALL" >> "$REPORT_FILE"
        printf '%s\n' "   - 或延长到期日获取时间价值" >> "$REPORT_FILE"
    fi

    printf '%s\n' "" >> "$REPORT_FILE"
    printf '%s\n' "---" >> "$REPORT_FILE"
    printf '%s\n' "" >> "$REPORT_FILE"
    printf '%s\n' "## 📈 价格目标" >> "$REPORT_FILE"
    printf '%s\n' "" >> "$REPORT_FILE"
    printf '%s\n' "| 场景 | 入场价 | 目标价 | 止损价 |" >> "$REPORT_FILE"
    printf '%s\n' "|------|--------|--------|--------|" >> "$REPORT_FILE"
    printf '%s\n' "| Covered Call | ${PRICE} | 5.50 | 4.40 |" >> "$REPORT_FILE"
    printf '%s\n' "" >> "$REPORT_FILE"
    printf '%s\n' "---" >> "$REPORT_FILE"
    printf '%s\n' "" >> "$REPORT_FILE"
    printf '%s\n' "*本报告由IV监控自动触发生成*" >> "$REPORT_FILE"

    echo "[$TIMESTAMP] 分析报告已生成: $REPORT_FILE" >> "$LOG_FILE"
    
    # 发送飞书通知（直接发送完整报告内容）
    WEBHOOK=$(cat "$WORKSPACE/skills/iv-monitor/config.json" 2>/dev/null | grep '"feishu_webhook"' | cut -d'"' -f4)
    
    if [ -n "$WEBHOOK" ]; then
        # 读取完整报告内容并发送
        REPORT_CONTENT=$(cat "$REPORT_FILE")
        
        MSG="${REPORT_CONTENT}

---
💡 快速操作：
回复'查看持仓'了解当前仓位
回复'Covered Call'查看详细策略"

        /usr/bin/curl -s -X POST "$WEBHOOK" \
            -H "Content-Type: application/json" \
            -d "{\"msg_type\":\"text\",\"content\":{\"text\":\"$MSG\"}}" \
            > /dev/null 2>&1
        
        echo "[$TIMESTAMP] 已发送完整分析报告到飞书" >> "$LOG_FILE"
    fi
    
    # 标记为已处理
    mv "$trigger_file" "$trigger_file.processed"
    echo "[$TIMESTAMP] 触发文件已处理: $(basename "$trigger_file")" >> "$LOG_FILE"
    
done

echo "[$TIMESTAMP] 触发处理完成" >> "$LOG_FILE"
