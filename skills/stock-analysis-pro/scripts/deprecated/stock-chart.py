#!/usr/bin/env python3
# stock-chart.py - 生成股票技术分析图表

import sys
import json
import os
from datetime import datetime, timedelta
import urllib.request
import urllib.parse

# Alpha Vantage API配置
API_KEY = os.environ.get("ALPHAVANTAGE_API_KEY", "demo")
CACHE_DIR = os.path.expanduser("~/.openclaw/workspace/stocks/市场数据")
OUTPUT_DIR = os.path.expanduser("~/.openclaw/workspace/stocks/图表输出/charts")

def get_cache_path(symbol, data_type):
    """获取缓存文件路径"""
    cache_dir = os.path.join(CACHE_DIR, data_type)
    os.makedirs(cache_dir, exist_ok=True)
    return os.path.join(cache_dir, f"{symbol}.json")

def is_cache_valid(cache_file, ttl_minutes=60):
    """检查缓存是否有效"""
    if not os.path.exists(cache_file):
        return False
    mtime = datetime.fromtimestamp(os.path.getmtime(cache_file))
    return datetime.now() - mtime < timedelta(minutes=ttl_minutes)

def fetch_daily_data(symbol):
    """获取日线数据"""
    cache_file = get_cache_path(symbol, "daily")
    
    if is_cache_valid(cache_file, ttl_minutes=60):
        with open(cache_file, 'r') as f:
            return json.load(f)
    
    # 调用Alpha Vantage API
    url = f"https://www.alphavantage.co/query?function=TIME_SERIES_DAILY&symbol={symbol}&apikey={API_KEY}"
    
    try:
        import ssl
        context = ssl.create_default_context()
        context.check_hostname = False
        context.verify_mode = ssl.CERT_NONE
        
        with urllib.request.urlopen(url, timeout=30, context=context) as response:
            data = json.loads(response.read().decode('utf-8'))
            
            if "Time Series (Daily)" not in data:
                print(f"错误: 无法获取数据 - {data.get('Note', data.get('Information', 'Unknown error'))}")
                return None
            
            # 保存缓存
            with open(cache_file, 'w') as f:
                json.dump(data, f)
            
            return data
    except Exception as e:
        print(f"请求失败: {e}")
        return None

def calculate_ma(prices, period):
    """计算移动平均线"""
    if len(prices) < period:
        return None
    return sum(prices[-period:]) / period

def calculate_rsi(prices, period=14):
    """计算RSI指标"""
    if len(prices) < period + 1:
        return None
    
    gains = []
    losses = []
    
    for i in range(1, period + 1):
        change = prices[-i] - prices[-i-1]
        if change > 0:
            gains.append(change)
            losses.append(0)
        else:
            gains.append(0)
            losses.append(abs(change))
    
    avg_gain = sum(gains) / period
    avg_loss = sum(losses) / period
    
    if avg_loss == 0:
        return 100
    
    rs = avg_gain / avg_loss
    rsi = 100 - (100 / (1 + rs))
    return rsi

def generate_chart_data(symbol, period_days=90):
    """生成图表数据"""
    data = fetch_daily_data(symbol)
    if not data:
        return None
    
    time_series = data.get("Time Series (Daily)", {})
    
    # 按日期排序
    dates = sorted(time_series.keys(), reverse=True)[:period_days]
    dates.reverse()  #  oldest first
    
    chart_data = {
        "symbol": symbol,
        "period": f"{period_days}天",
        "generated_at": datetime.now().isoformat(),
        "data": []
    }
    
    closes = []
    
    for date in dates:
        daily = time_series[date]
        close = float(daily["4. close"])
        closes.append(close)
        
        item = {
            "date": date,
            "open": float(daily["1. open"]),
            "high": float(daily["2. high"]),
            "low": float(daily["3. low"]),
            "close": close,
            "volume": int(daily["5. volume"])
        }
        
        # 计算MA
        for ma_period in [5, 10, 20, 60]:
            if len(closes) >= ma_period:
                item[f"ma{ma_period}"] = round(sum(closes[-ma_period:]) / ma_period, 4)
        
        chart_data["data"].append(item)
    
    # 计算当前RSI
    if len(closes) >= 15:
        chart_data["current_rsi"] = round(calculate_rsi(closes), 2)
    
    # 计算支撑阻力位（简化版：最近20日高低点）
    recent_highs = [float(time_series[d]["2. high"]) for d in dates[-20:]]
    recent_lows = [float(time_series[d]["3. low"]) for d in dates[-20:]]
    chart_data["support"] = round(min(recent_lows), 2)
    chart_data["resistance"] = round(max(recent_highs), 2)
    
    return chart_data

def generate_ascii_chart(chart_data, width=60, height=15):
    """生成ASCII字符图表"""
    if not chart_data or not chart_data["data"]:
        return "无数据"
    
    symbol = chart_data["symbol"]
    data = chart_data["data"]
    
    closes = [d["close"] for d in data]
    max_price = max(closes)
    min_price = min(closes)
    price_range = max_price - min_price if max_price != min_price else 1
    
    lines = []
    lines.append(f"📈 {symbol} K线走势 ({chart_data['period']})")
    lines.append(f"支撑: ${chart_data.get('support', 'N/A')}  阻力: ${chart_data.get('resistance', 'N/A')}  RSI: {chart_data.get('current_rsi', 'N/A')}")
    lines.append("")
    
    # Y轴标签
    y_labels = []
    for i in range(height + 1):
        price = max_price - (price_range * i / height)
        y_labels.append(f"${price:7.2f}")
    
    # 生成图表
    for row in range(height + 1):
        price_level = max_price - (price_range * row / height)
        line = y_labels[row] + " │"
        
        # 计算每个数据点在该行的显示
        step = max(1, len(data) // width)
        for i in range(0, len(data), step):
            d = data[i]
            if d["high"] >= price_level >= d["low"]:
                if abs(d["close"] - price_level) < price_range / height / 2:
                    line += "●"  # 收盘价
                elif abs(d["open"] - price_level) < price_range / height / 2:
                    line += "○"  # 开盘价
                else:
                    line += "│"  # K线实体
            elif d.get("ma20") and abs(d["ma20"] - price_level) < price_range / height / 2:
                line += "─"  # MA20
            else:
                line += " "
        
        lines.append(line)
    
    lines.append("      └" + "─" * min(len(data), width))
    lines.append(f"       最近{min(len(data), width)}个交易日")
    
    return "\n".join(lines)

def save_chart_json(chart_data):
    """保存图表数据为JSON"""
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    output_file = os.path.join(OUTPUT_DIR, f"{chart_data['symbol']}_chart.json")
    
    with open(output_file, 'w') as f:
        json.dump(chart_data, f, indent=2)
    
    return output_file

def main():
    if len(sys.argv) < 2:
        print("用法: stock-chart.py <股票代码> [天数]")
        print("示例: stock-chart.py NIO")
        print("       stock-chart.py TSLA 60")
        sys.exit(1)
    
    symbol = sys.argv[1].upper()
    period = int(sys.argv[2]) if len(sys.argv) > 2 else 90
    
    print(f"正在生成 {symbol} 的{period}天技术分析图表...")
    print("")
    
    chart_data = generate_chart_data(symbol, period)
    
    if not chart_data:
        print("生成失败，请检查股票代码或API限制")
        sys.exit(1)
    
    # 输出ASCII图表
    ascii_chart = generate_ascii_chart(chart_data)
    print(ascii_chart)
    print("")
    
    # 保存JSON数据
    output_file = save_chart_json(chart_data)
    print(f"✅ 图表数据已保存: {output_file}")
    
    # 输出关键指标
    latest = chart_data["data"][-1]
    print(f"\n📊 {symbol} 关键指标:")
    print(f"  最新价: ${latest['close']}")
    print(f"  MA5:  ${latest.get('ma5', 'N/A')}")
    print(f"  MA10: ${latest.get('ma10', 'N/A')}")
    print(f"  MA20: ${latest.get('ma20', 'N/A')}")
    print(f"  MA60: ${latest.get('ma60', 'N/A')}")
    print(f"  RSI:  {chart_data.get('current_rsi', 'N/A')}")
    print(f"  支撑: ${chart_data['support']}")
    print(f"  阻力: ${chart_data['resistance']}")

if __name__ == "__main__":
    main()
