#!/bin/bash
# feishu-notify.sh - 发送消息到当前飞书对话

# 获取当前对话的chat_id（从你的用户ID）
CHAT_ID="user:ou_811cb3efbe1f086d79573ee8dc193ad3"
ACCOUNT_ID="default"

# 消息内容
MESSAGE="$1"

if [ -z "$MESSAGE" ]; then
    echo "用法: feishu-notify.sh '消息内容'"
    exit 1
fi

# 使用openclaw命令发送消息到飞书
# 注意：这需要openclaw CLI支持message发送功能

echo "发送消息到飞书..."
echo "内容: $MESSAGE"

# 方式1: 如果openclaw支持直接发送
# openclaw message send --channel feishu --target "$CHAT_ID" --text "$MESSAGE"

# 方式2: 使用curl调用飞书API（需要bot token）
# 这需要配置飞书bot的app_id和app_secret

echo ""
echo "⚠️  注意: 自动推送需要配置飞书Bot的API凭证"
echo "当前仅支持手动在对话中触发"

# 临时方案：输出消息内容，由用户在对话中手动发送
echo ""
echo "📱 请复制以下内容发送到飞书:"
echo "================================"
echo "$MESSAGE"
echo "================================"
