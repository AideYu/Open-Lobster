#!/bin/bash
# archive-hook.sh - 报告归档钩子
# 在 Stock-Analysis-Skill 生成报告后调用此钩子进行归档
# 
# 使用方法：
#   1. 生成报告后保存到临时文件
#   2. 调用此钩子：bash archive-hook.sh /path/to/report.md

REPORT_FILE=$1

if [ -z "$REPORT_FILE" ]; then
    echo "用法: archive-hook.sh <报告文件路径>"
    exit 1
fi

if [ ! -f "$REPORT_FILE" ]; then
    echo "错误: 报告文件不存在: $REPORT_FILE"
    exit 1
fi

# 读取报告内容并调用归档脚本
cat "$REPORT_FILE" | bash ~/.openclaw/workspace-stock-investor/skills/Stock-Analysis-Skill/scripts/auto-archive.sh
