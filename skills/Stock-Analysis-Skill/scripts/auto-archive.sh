#!/bin/bash
# auto-archive.sh - Stock-Analysis-Skill 报告自动归档
# 将生成的决策看板自动保存到 stocks/NIO/analysis/

WORKSPACE="$HOME/.openclaw/workspace"
ARCHIVE_DIR="$WORKSPACE/stocks/NIO/analysis"
README_FILE="$WORKSPACE/stocks/NIO/README.md"
LOG_FILE="$WORKSPACE/skills/Stock-Analysis-Skill/logs/archive.log"

# 创建目录
mkdir -p "$ARCHIVE_DIR" "$(dirname "$LOG_FILE")"

# 获取日期
DATE=$(date +"%Y-%m-%d")
TIME=$(date +"%H:%M")
ARCHIVE_FILE="$ARCHIVE_DIR/${DATE}-决策看板.md"

echo "[$(date +"%Y-%m-%dT%H:%M:%S")] 开始归档..." >> "$LOG_FILE"

# 检查今日是否已归档（避免重复）
if [ -f "$ARCHIVE_FILE" ]; then
    echo "[$(date +"%Y-%m-%dT%H:%M:%S")] 今日报告已存在，跳过归档" >> "$LOG_FILE"
    exit 0
fi

# 从标准输入读取报告内容
REPORT_CONTENT=$(cat)

# 检查内容是否为空
if [ -z "$REPORT_CONTENT" ]; then
    echo "[$(date +"%Y-%m-%dT%H:%M:%S")] 错误：报告内容为空" >> "$LOG_FILE"
    exit 1
fi

# 保存报告到归档目录
echo "$REPORT_CONTENT" > "$ARCHIVE_FILE"
echo "[$(date +"%Y-%m-%dT%H:%M:%S")] 报告已保存: $ARCHIVE_FILE" >> "$LOG_FILE"

# 更新 README.md 添加分析链接（如果不存在）
LINK_ENTRY="- [${DATE} 决策看板](./analysis/${DATE}-决策看板.md)（来源：Stock-Analysis-Skill）"

if [ -f "$README_FILE" ]; then
    # 检查链接是否已存在
    if ! grep -q "${DATE} 决策看板" "$README_FILE"; then
        # 在 "### 分析报告" 后添加新链接
        # 使用临时文件处理
        awk -v link="$LINK_ENTRY" '
            /### 分析报告/ {
                print
                print link
                next
            }
            { print }
        ' "$README_FILE" > "$README_FILE.tmp" && mv "$README_FILE.tmp" "$README_FILE"
        
        echo "[$(date +"%Y-%m-%dT%H:%M:%S")] README.md 已更新" >> "$LOG_FILE"
    else
        echo "[$(date +"%Y-%m-%dT%H:%M:%S")] README.md 链接已存在" >> "$LOG_FILE"
    fi
else
    echo "[$(date +"%Y-%m-%dT%H:%M:%S")] 警告: README.md 不存在" >> "$LOG_FILE"
fi

# 发送飞书通知
CONFIG_FILE="$WORKSPACE/skills/iv-monitor/config.json"
WEBHOOK=$(cat "$CONFIG_FILE" 2>/dev/null | grep '"feishu_webhook"' | cut -d'"' -f4)

if [ -n "$WEBHOOK" ]; then
    MSG="📄 分析报告已归档

股票：NIO
日期：${DATE} ${TIME}
文件：${DATE}-决策看板.md

📊 报告已保存至投资档案
💡 查看历史分析：stocks/NIO/analysis/"

    /usr/bin/curl -s -X POST "$WEBHOOK" \
        -H "Content-Type: application/json" \
        -d "{\"msg_type\":\"text\",\"content\":{\"text\":\"$MSG\"}}" \
        > /dev/null 2>&1
    
    echo "[$(date +"%Y-%m-%dT%H:%M:%S")] 飞书通知已发送" >> "$LOG_FILE"
fi

echo "[$(date +"%Y-%m-%dT%H:%M:%S")] 归档完成" >> "$LOG_FILE"
echo "✅ 归档完成: $ARCHIVE_FILE"
