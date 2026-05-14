#!/usr/bin/env python3
# feishu-stock-alert.py - 飞书股票推送

import sys
import json
import os
import urllib.request
import urllib.parse

# 飞书Webhook配置
FEISHU_WEBHOOK = "https://open.feishu.cn/open-apis/bot/v2/hook/你的Webhook密钥"

def send_feishu_message(title, content, msg_type="text"):
    """发送飞书消息"""
    
    # 这里需要从配置文件读取实际的webhook
    config_file = os.path.expanduser("~/.openclaw/workspace-stock-investor/skills/stock-analysis-pro/config.json")
    webhook = None
    
    try:
        with open(config_file, 'r') as f:
            config = json.load(f)
            webhook = config.get("notifications", {}).get("feishu_webhook", "")
    except:
        pass
    
    if not webhook or webhook == "你的飞书机器人Webhook地址":
        print("⚠️ 飞书Webhook未配置")
        print(f"请在 {config_file} 中配置 notifications.feishu_webhook")
        print("或直接在飞书群中添加机器人获取Webhook地址")
        return False
    
    # 构建消息卡片
    if msg_type == "markdown":
        message = {
            "msg_type": "interactive",
            "card": {
                "config": {"wide_screen_mode": True},
                "header": {
                    "title": {"tag": "plain_text", "content": title},
                    "template": "blue"
                },
                "elements": [
                    {
                        "tag": "div",
                        "text": {"tag": "lark_md", "content": content}
                    }
                ]
            }
        }
    else:
        message = {
            "msg_type": "text",
            "content": {"text": f"{title}\n\n{content}"}
        }
    
    # 发送请求
    headers = {'Content-Type': 'application/json'}
    data = json.dumps(message).encode('utf-8')
    
    try:
        import ssl
        context = ssl.create_default_context()
        context.check_hostname = False
        context.verify_mode = ssl.CERT_NONE
        
        req = urllib.request.Request(webhook, data=data, headers=headers, method='POST')
        with urllib.request.urlopen(req, timeout=30, context=context) as response:
            result = json.loads(response.read().decode('utf-8'))
            if result.get("code") == 0:
                print(f"✅ 飞书消息发送成功")
                return True
            else:
                print(f"❌ 发送失败: {result}")
                return False
    except Exception as e:
        print(f"❌ 发送失败: {e}")
        return False

def send_price_alert(symbol, price, change, change_pct):
    """发送股价异动提醒"""
    
    # 确定颜色
    if change_pct > 0:
        color = "🔴"
        trend = "上涨"
    elif change_pct < 0:
        color = "🟢"
        trend = "下跌"
    else:
        color = "⚪"
        trend = "平盘"
    
    title = f"{color} {symbol} 股价{trend} {abs(change_pct):.2f}%"
    
    content = f"""
**股票**: {symbol}
**当前价格**: ${price}
**涨跌**: ${change} ({change_pct:+.2f}%)
**时间**: {get_current_time()}

---
数据来源: Alpha Vantage
"""
    
    return send_feishu_message(title, content, "markdown")

def send_earnings_reminder(symbol, earnings_date, days_left):
    """发送财报提醒"""
    
    if days_left == 0:
        title = f"📊 {symbol} 今天发布财报"
        urgency = "**⚠️ 就在今天！**"
    elif days_left == 1:
        title = f"📊 {symbol} 明天发布财报"
        urgency = "**⏰ 明天发布**"
    elif days_left <= 3:
        title = f"📊 {symbol} {days_left}天后发布财报"
        urgency = f"**还剩 {days_left} 天**"
    else:
        title = f"📊 {symbol} 财报提醒"
        urgency = f"还有 {days_left} 天"
    
    content = f"""
**股票**: {symbol}
**财报日期**: {earnings_date}
**倒计时**: {urgency}

**建议操作**:
- 财报前保持观望
- 准备好财报后的应对方案
- 关注盘前/盘后股价反应

---
数据来源: 财报日历
"""
    
    return send_feishu_message(title, content, "markdown")

def send_daily_report():
    """发送每日收盘报告"""
    
    # 读取持仓
    portfolio_file = os.path.expanduser("~/.openclaw/workspace/stocks/portfolio.json")
    
    try:
        with open(portfolio_file, 'r') as f:
            portfolio = json.load(f)
    except:
        print("⚠️ 未找到持仓配置文件")
        return False
    
    # 构建报告内容
    holdings = portfolio.get("holdings", [])
    
    content_lines = [f"**持仓盈亏摘要** ({get_current_time()})\n"]
    
    for holding in holdings:
        symbol = holding.get("symbol", "N/A")
        shares = holding.get("shares", 0)
        cost = holding.get("cost_basis", 0)
        
        # 这里需要调用实时行情API获取当前价格
        # 简化版：显示持仓信息
        content_lines.append(f"• **{symbol}**: {shares}股 @ 成本${cost}")
    
    content_lines.append("\n---")
    content_lines.append("📈 查看详细报告请访问工作区")
    
    title = "📊 每日收盘报告"
    content = "\n".join(content_lines)
    
    return send_feishu_message(title, content, "markdown")

def get_current_time():
    """获取当前时间"""
    from datetime import datetime
    return datetime.now().strftime("%Y-%m-%d %H:%M")

def main():
    if len(sys.argv) < 2:
        print("用法: feishu-stock-alert.py <命令> [参数]")
        print("")
        print("命令:")
        print("  price <股票> <价格> <涨跌> <涨跌幅>  - 发送股价提醒")
        print("  earnings <股票> <日期> <天数>     - 发送财报提醒")
        print("  daily                              - 发送每日报告")
        print("  test                               - 测试连接")
        print("")
        print("示例:")
        print("  feishu-stock-alert.py price NIO 4.61 -0.13 -2.75")
        print("  feishu-stock-alert.py earnings NIO 2026-03-10 6")
        print("  feishu-stock-alert.py daily")
        sys.exit(1)
    
    command = sys.argv[1]
    
    if command == "price" and len(sys.argv) >= 6:
        symbol = sys.argv[2]
        price = float(sys.argv[3])
        change = float(sys.argv[4])
        change_pct = float(sys.argv[5])
        send_price_alert(symbol, price, change, change_pct)
    
    elif command == "earnings" and len(sys.argv) >= 5:
        symbol = sys.argv[2]
        earnings_date = sys.argv[3]
        days_left = int(sys.argv[4])
        send_earnings_reminder(symbol, earnings_date, days_left)
    
    elif command == "daily":
        send_daily_report()
    
    elif command == "test":
        send_feishu_message("🧪 测试消息", "飞书推送功能测试成功！\n\n如果您看到这条消息，说明配置正确。")
    
    else:
        print("未知命令或参数不足")
        sys.exit(1)

if __name__ == "__main__":
    main()
