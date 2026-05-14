#!/usr/bin/env python3
# earnings-calendar-pro.py - 专业财报日历管理

import sys
import json
import os
from datetime import datetime, timedelta
import urllib.request

# 配置
PORTFOLIO_FILE = os.path.expanduser("~/.openclaw/workspace/stocks/portfolio.json")
EARNINGS_CACHE = os.path.expanduser("~/.openclaw/workspace/stocks/财报日历/earnings-data.json")
API_KEY = os.environ.get("ALPHAVANTAGE_API_KEY", "demo")

def load_portfolio():
    """加载持仓配置"""
    try:
        with open(PORTFOLIO_FILE, 'r') as f:
            return json.load(f)
    except:
        return {"holdings": [], "earnings_calendar": []}

def save_portfolio(data):
    """保存持仓配置"""
    with open(PORTFOLIO_FILE, 'w') as f:
        json.dump(data, f, indent=2)

def fetch_earnings_data(symbol):
    """从Alpha Vantage获取财报数据"""
    cache_file = os.path.expanduser(f"~/.openclaw/workspace/stocks/财报日历/{symbol}-earnings.json")
    
    # 检查缓存（缓存7天）
    if os.path.exists(cache_file):
        mtime = datetime.fromtimestamp(os.path.getmtime(cache_file))
        if datetime.now() - mtime < timedelta(days=7):
            with open(cache_file, 'r') as f:
                return json.load(f)
    
    # 调用API
    url = f"https://www.alphavantage.co/query?function=EARNINGS&symbol={symbol}&apikey={API_KEY}"
    
    try:
        import ssl
        context = ssl.create_default_context()
        context.check_hostname = False
        context.verify_mode = ssl.CERT_NONE
        
        with urllib.request.urlopen(url, timeout=30, context=context) as response:
            data = json.loads(response.read().decode('utf-8'))
            
            if "quarterlyEarnings" in data:
                with open(cache_file, 'w') as f:
                    json.dump(data, f)
                return data
    except Exception as e:
        print(f"获取{symbol}财报数据失败: {e}")
    
    return None

def get_next_earnings_date(symbol):
    """获取下次财报日期（使用估算）"""
    # Alpha Vantage免费版不提供未来财报日期，使用历史数据估算
    data = fetch_earnings_data(symbol)
    
    if not data or "quarterlyEarnings" not in data:
        return None
    
    earnings = data["quarterlyEarnings"]
    if not earnings:
        return None
    
    # 获取最近的财报日期
    latest = earnings[0]
    latest_date = datetime.strptime(latest["fiscalDateEnding"], "%Y-%m-%d")
    
    # 估算下次财报日期（季度报告，约3个月后）
    next_date = latest_date + timedelta(days=90)
    
    return {
        "symbol": symbol,
        "last_report_date": latest["fiscalDateEnding"],
        "estimated_next_date": next_date.strftime("%Y-%m-%d"),
        "last_eps": latest.get("reportedEPS", "N/A"),
        "last_surprise": latest.get("surprisePercentage", "N/A")
    }

def add_earnings_alert(symbol, date, expected_eps=None, notes=""):
    """添加财报提醒"""
    portfolio = load_portfolio()
    
    # 检查是否已存在
    calendar = portfolio.get("earnings_calendar", [])
    for item in calendar:
        if item["symbol"] == symbol:
            item["date"] = date
            item["expected_eps"] = expected_eps or item.get("expected_eps")
            item["notes"] = notes or item.get("notes")
            break
    else:
        calendar.append({
            "symbol": symbol,
            "date": date,
            "expected_eps": expected_eps,
            "notes": notes,
            "added_at": datetime.now().isoformat()
        })
    
    portfolio["earnings_calendar"] = calendar
    save_portfolio(portfolio)
    print(f"✅ 已添加 {symbol} 财报提醒: {date}")

def list_earnings_alerts():
    """列出所有财报提醒"""
    portfolio = load_portfolio()
    calendar = portfolio.get("earnings_calendar", [])
    
    if not calendar:
        print("📭 暂无财报提醒")
        return
    
    today = datetime.now().date()
    
    print("📅 财报日历")
    print("=" * 60)
    
    # 按日期排序
    sorted_calendar = sorted(calendar, key=lambda x: x["date"])
    
    for item in sorted_calendar:
        symbol = item["symbol"]
        date_str = item["date"]
        date_obj = datetime.strptime(date_str, "%Y-%m-%d").date()
        days_left = (date_obj - today).days
        
        # 状态标记
        if days_left < 0:
            status = "📊 已发布"
        elif days_left == 0:
            status = "🔥 今天"
        elif days_left <= 3:
            status = f"⏰ {days_left}天后"
        else:
            status = f"📌 {days_left}天后"
        
        expected = item.get("expected_eps", "N/A")
        notes = item.get("notes", "")
        
        print(f"{status} | {symbol:6} | {date_str} | 预期EPS: {expected}")
        if notes:
            print(f"      备注: {notes}")
    
    print("=" * 60)

def get_upcoming_earnings(days=7):
    """获取近期财报（默认7天内）"""
    portfolio = load_portfolio()
    calendar = portfolio.get("earnings_calendar", [])
    
    today = datetime.now().date()
    upcoming = []
    
    for item in calendar:
        date_obj = datetime.strptime(item["date"], "%Y-%m-%d").date()
        days_left = (date_obj - today).days
        
        if 0 <= days_left <= days:
            item["days_left"] = days_left
            upcoming.append(item)
    
    return sorted(upcoming, key=lambda x: x["date"])

def generate_earnings_report():
    """生成财报前瞻报告"""
    upcoming = get_upcoming_earnings(30)
    
    if not upcoming:
        print("📭 未来30天内暂无财报")
        return
    
    report_lines = []
    report_lines.append("# 财报前瞻报告")
    report_lines.append(f"生成时间: {datetime.now().strftime('%Y-%m-%d %H:%M')}")
    report_lines.append("")
    report_lines.append("## 即将发布的财报")
    report_lines.append("")
    
    for item in upcoming:
        symbol = item["symbol"]
        date = item["date"]
        days = item["days_left"]
        expected = item.get("expected_eps", "N/A")
        
        report_lines.append(f"### {symbol}")
        report_lines.append(f"- **发布日期**: {date} (还有{days}天)")
        report_lines.append(f"- **预期EPS**: {expected}")
        
        # 获取历史财报数据
        hist = fetch_earnings_data(symbol)
        if hist and "quarterlyEarnings" in hist:
            earnings = hist["quarterlyEarnings"][:4]  # 最近4个季度
            report_lines.append("- **历史表现**:")
            for q in earnings:
                eps = q.get("reportedEPS", "N/A")
                surprise = q.get("surprisePercentage", "N/A")
                report_lines.append(f"  - {q['fiscalDateEnding']}: EPS {eps} (惊喜{surprise}%)")
        
        report_lines.append("")
    
    report_lines.append("## 建议策略")
    report_lines.append("- 财报前保持观望")
    report_lines.append("- 准备好财报后的应对方案")
    report_lines.append("- 关注盘前/盘后股价反应")
    
    report = "\n".join(report_lines)
    
    # 保存报告
    report_file = os.path.expanduser(f"~/.openclaw/workspace/stocks/自动报告/earnings-preview-{datetime.now().strftime('%Y%m%d')}.md")
    os.makedirs(os.path.dirname(report_file), exist_ok=True)
    with open(report_file, 'w') as f:
        f.write(report)
    
    print(report)
    print(f"\n💾 报告已保存: {report_file}")

def main():
    if len(sys.argv) < 2:
        print("用法: earnings-calendar-pro.py <命令> [参数]")
        print("")
        print("命令:")
        print("  list                          列出所有财报提醒")
        print("  add <股票> <日期> [预期EPS]   添加财报提醒")
        print("  remove <股票>                删除财报提醒")
        print("  upcoming [天数]               查看近期财报（默认7天）")
        print("  report                        生成财报前瞻报告")
        print("  fetch <股票>                 获取财报历史数据")
        print("")
        print("示例:")
        print("  earnings-calendar-pro.py add NIO 2026-03-10 -3.37")
        print("  earnings-calendar-pro.py list")
        print("  earnings-calendar-pro.py upcoming")
        print("  earnings-calendar-pro.py report")
        sys.exit(1)
    
    command = sys.argv[1]
    
    if command == "list":
        list_earnings_alerts()
    
    elif command == "add" and len(sys.argv) >= 4:
        symbol = sys.argv[2].upper()
        date = sys.argv[3]
        expected_eps = sys.argv[4] if len(sys.argv) > 4 else None
        add_earnings_alert(symbol, date, expected_eps)
    
    elif command == "remove" and len(sys.argv) >= 3:
        symbol = sys.argv[2].upper()
        portfolio = load_portfolio()
        portfolio["earnings_calendar"] = [e for e in portfolio.get("earnings_calendar", []) if e["symbol"] != symbol]
        save_portfolio(portfolio)
        print(f"✅ 已删除 {symbol} 的财报提醒")
    
    elif command == "upcoming":
        days = int(sys.argv[2]) if len(sys.argv) > 2 else 7
        upcoming = get_upcoming_earnings(days)
        
        if not upcoming:
            print(f"📭 未来{days}天内暂无财报")
        else:
            print(f"📅 未来{days}天内的财报:")
            print("=" * 50)
            for item in upcoming:
                print(f"⏰ {item['days_left']}天后 | {item['symbol']:6} | {item['date']}")
    
    elif command == "report":
        generate_earnings_report()
    
    elif command == "fetch" and len(sys.argv) >= 3:
        symbol = sys.argv[2].upper()
        data = fetch_earnings_data(symbol)
        if data:
            print(f"📊 {symbol} 财报历史:")
            for q in data.get("quarterlyEarnings", [])[:4]:
                print(f"  {q['fiscalDateEnding']}: EPS {q.get('reportedEPS', 'N/A')}")
        else:
            print(f"❌ 无法获取 {symbol} 财报数据")
    
    else:
        print("未知命令或参数不足")
        sys.exit(1)

if __name__ == "__main__":
    main()
