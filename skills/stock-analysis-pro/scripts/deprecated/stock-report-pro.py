#!/usr/bin/env python3
# stock-report-pro.py - 专业报告生成器

import sys
import json
import os
from datetime import datetime, timedelta

# 配置
WORKSPACE = os.path.expanduser("~/.openclaw/workspace")
STOCKS_DIR = f"{WORKSPACE}/stocks"
REPORTS_DIR = f"{STOCKS_DIR}/自动报告"
PORTFOLIO_FILE = f"{STOCKS_DIR}/portfolio.json"

def ensure_dirs():
    """确保目录存在"""
    for d in [f"{REPORTS_DIR}/daily", f"{REPORTS_DIR}/weekly", f"{REPORTS_DIR}/earnings"]:
        os.makedirs(d, exist_ok=True)

def load_portfolio():
    """加载持仓"""
    try:
        with open(PORTFOLIO_FILE, 'r') as f:
            return json.load(f)
    except:
        return {"holdings": []}

def load_quote_cache(symbol):
    """加载行情缓存"""
    cache_file = f"{STOCKS_DIR}/市场数据/quotes/{symbol}.json"
    try:
        with open(cache_file, 'r') as f:
            return json.load(f)
    except:
        return None

def generate_daily_report():
    """生成每日收盘报告"""
    ensure_dirs()
    portfolio = load_portfolio()
    holdings = portfolio.get("holdings", [])
    
    today = datetime.now()
    report_date = today.strftime("%Y-%m-%d")
    
    report_lines = []
    report_lines.append(f"# 📊 每日收盘报告 - {report_date}")
    report_lines.append("")
    report_lines.append(f"**生成时间**: {today.strftime('%H:%M')}")
    report_lines.append("")
    
    # 市场概况
    report_lines.append("## 📈 市场概况")
    report_lines.append("")
    
    total_value = 0
    total_cost = 0
    
    for holding in holdings:
        symbol = holding.get("symbol", "N/A")
        shares = holding.get("shares", 0)
        cost = holding.get("cost_basis", 0)
        
        # 获取实时行情
        quote = load_quote_cache(symbol)
        
        if quote:
            price = float(quote.get("price", 0))
            change = float(quote.get("change", 0))
            change_pct = quote.get("change_percent", "0%")
            
            market_value = shares * price
            cost_basis = shares * cost
            pnl = market_value - cost_basis
            pnl_pct = (pnl / cost_basis * 100) if cost_basis > 0 else 0
            
            total_value += market_value
            total_cost += cost_basis
            
            emoji = "🔴" if change >= 0 else "🟢"
            
            report_lines.append(f"### {symbol}")
            report_lines.append(f"- **持仓**: {shares:,}股 @ 成本${cost}")
            report_lines.append(f"- **现价**: ${price} ({change_pct})")
            report_lines.append(f"- **市值**: ${market_value:,.2f}")
            report_lines.append(f"- **盈亏**: {emoji} ${pnl:+,.2f} ({pnl_pct:+.2f}%)")
            report_lines.append("")
        else:
            report_lines.append(f"### {symbol}")
            report_lines.append(f"- **持仓**: {shares:,}股 @ 成本${cost}")
            report_lines.append(f"- ⚠️ 暂无实时行情数据")
            report_lines.append("")
    
    # 汇总
    if total_cost > 0:
        total_pnl = total_value - total_cost
        total_pnl_pct = total_pnl / total_cost * 100
        emoji = "🔴" if total_pnl >= 0 else "🟢"
        
        report_lines.append("## 💰 持仓汇总")
        report_lines.append("")
        report_lines.append(f"- **总成本**: ${total_cost:,.2f}")
        report_lines.append(f"- **总市值**: ${total_value:,.2f}")
        report_lines.append(f"- **总盈亏**: {emoji} ${total_pnl:+,.2f} ({total_pnl_pct:+.2f}%)")
        report_lines.append("")
    
    # 明日关注
    report_lines.append("## 📅 明日关注")
    report_lines.append("")
    
    # 检查财报
    earnings = portfolio.get("earnings_calendar", [])
    tomorrow = (today + timedelta(days=1)).strftime("%Y-%m-%d")
    tomorrow_earnings = [e for e in earnings if e["date"] == tomorrow]
    
    if tomorrow_earnings:
        for e in tomorrow_earnings:
            report_lines.append(f"- 📊 **{e['symbol']}** 发布财报")
    else:
        report_lines.append("- 暂无重要事件")
    
    report_lines.append("")
    report_lines.append("---")
    report_lines.append(f"*报告由OpenClaw股票分析助手生成*")
    
    report = "\n".join(report_lines)
    
    # 保存报告
    report_file = f"{REPORTS_DIR}/daily/{report_date}.md"
    with open(report_file, 'w') as f:
        f.write(report)
    
    print(report)
    print(f"\n💾 报告已保存: {report_file}")
    
    return report_file

def generate_weekly_report():
    """生成周报"""
    ensure_dirs()
    portfolio = load_portfolio()
    
    today = datetime.now()
    week_num = today.strftime("%W")
    year = today.strftime("%Y")
    
    report_lines = []
    report_lines.append(f"# 📈 周报 - {year}年第{week_num}周")
    report_lines.append("")
    report_lines.append(f"**统计周期**: {today.strftime('%Y-%m-%d')}")
    report_lines.append("")
    
    # 本周大事记
    report_lines.append("## 📅 本周大事记")
    report_lines.append("")
    
    earnings = portfolio.get("earnings_calendar", [])
    this_week_start = today - timedelta(days=today.weekday())
    this_week_end = this_week_start + timedelta(days=6)
    
    week_earnings = []
    for e in earnings:
        e_date = datetime.strptime(e["date"], "%Y-%m-%d")
        if this_week_start <= e_date <= this_week_end:
            week_earnings.append(e)
    
    if week_earnings:
        for e in week_earnings:
            report_lines.append(f"- 📊 {e['symbol']} - {e['date']}")
    else:
        report_lines.append("- 本周无重要财报事件")
    
    report_lines.append("")
    
    # 持仓回顾
    report_lines.append("## 💼 持仓回顾")
    report_lines.append("")
    report_lines.append("本周持仓变动：")
    report_lines.append("- 待补充")
    report_lines.append("")
    
    # 下周计划
    report_lines.append("## 📋 下周计划")
    report_lines.append("")
    report_lines.append("- 关注持仓财报表现")
    report_lines.append("- 根据市场情况调整策略")
    report_lines.append("")
    
    report_lines.append("---")
    report_lines.append("*报告由OpenClaw股票分析助手生成*")
    
    report = "\n".join(report_lines)
    
    # 保存
    report_file = f"{REPORTS_DIR}/weekly/{year}-W{week_num}.md"
    with open(report_file, 'w') as f:
        f.write(report)
    
    print(report)
    print(f"\n💾 报告已保存: {report_file}")

def generate_earnings_post_report(symbol, actual_eps, reaction):
    """生成财报复盘报告"""
    ensure_dirs()
    
    today = datetime.now().strftime("%Y-%m-%d")
    
    report_lines = []
    report_lines.append(f"# 📊 {symbol} 财报复盘 - {today}")
    report_lines.append("")
    report_lines.append(f"**发布日期**: {today}")
    report_lines.append("")
    
    report_lines.append(f"## 📈 {symbol} 财报数据")
    report_lines.append("")
    report_lines.append(f"- **实际EPS**: {actual_eps}")
    report_lines.append(f"- **市场预期**: 待补充")
    report_lines.append(f"- **惊喜/失望**: 待补充")
    report_lines.append("")
    
    report_lines.append("## 🎯 市场反应")
    report_lines.append("")
    report_lines.append(f"{reaction}")
    report_lines.append("")
    
    report_lines.append("## 💡 策略调整")
    report_lines.append("")
    report_lines.append("- 根据财报结果调整持仓")
    report_lines.append("")
    
    report_lines.append("---")
    report_lines.append("*报告由OpenClaw股票分析助手生成*")
    
    report = "\n".join(report_lines)
    
    report_file = f"{REPORTS_DIR}/earnings/{symbol}-{today}-post.md"
    with open(report_file, 'w') as f:
        f.write(report)
    
    print(report)
    print(f"\n💾 报告已保存: {report_file}")

def main():
    if len(sys.argv) < 2:
        print("用法: stock-report-pro.py <类型> [参数]")
        print("")
        print("类型:")
        print("  daily                    生成每日收盘报告")
        print("  weekly                   生成周报")
        print("  earnings-post <股票>     生成财报复盘")
        print("")
        print("示例:")
        print("  stock-report-pro.py daily")
        print("  stock-report-pro.py weekly")
        print("  stock-report-pro.py earnings-post NIO")
        sys.exit(1)
    
    report_type = sys.argv[1]
    
    if report_type == "daily":
        generate_daily_report()
    
    elif report_type == "weekly":
        generate_weekly_report()
    
    elif report_type == "earnings-post" and len(sys.argv) >= 3:
        symbol = sys.argv[2]
        actual_eps = sys.argv[3] if len(sys.argv) > 3 else "待填写"
        reaction = " ".join(sys.argv[4:]) if len(sys.argv) > 4 else "待填写"
        generate_earnings_post_report(symbol, actual_eps, reaction)
    
    else:
        print("未知报告类型或参数不足")
        sys.exit(1)

if __name__ == "__main__":
    main()
