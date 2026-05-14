#!/usr/bin/env python3
# stock-quote-yf.py - 使用Yahoo Finance获取实时行情

import sys
import json
import os
from datetime import datetime

# 添加缓存目录
CACHE_DIR = os.path.expanduser("~/.openclaw/workspace/stocks/市场数据/quotes")
os.makedirs(CACHE_DIR, exist_ok=True)

def get_cache_path(symbol):
    return os.path.join(CACHE_DIR, f"{symbol.upper()}.json")

def is_cache_valid(cache_file, ttl_seconds=300):  # 5分钟缓存
    if not os.path.exists(cache_file):
        return False
    mtime = os.path.getmtime(cache_file)
    return (datetime.now().timestamp() - mtime) < ttl_seconds

def get_stock_quote(symbol):
    """从Yahoo Finance获取股票行情"""
    symbol = symbol.upper()
    cache_file = get_cache_path(symbol)
    
    # 检查缓存
    if is_cache_valid(cache_file):
        with open(cache_file, 'r') as f:
            return json.load(f)
    
    try:
        import yfinance as yf
        
        # 获取股票数据
        ticker = yf.Ticker(symbol)
        
        # 获取今日数据（1分钟粒度，最近1天）
        data = ticker.history(period="1d", interval="1m")
        
        if data.empty:
            print(f"错误: 无法获取 {symbol} 数据")
            return None
        
        # 获取最新数据
        latest = data.iloc[-1]
        
        # 获取昨日收盘用于计算涨跌
        hist = ticker.history(period="2d")
        if len(hist) >= 2:
            prev_close = hist.iloc[-2]['Close']
        else:
            prev_close = latest['Close']
        
        change = latest['Close'] - prev_close
        change_pct = (change / prev_close) * 100 if prev_close != 0 else 0
        
        # 获取更多信息
        info = ticker.info
        
        result = {
            "symbol": symbol,
            "price": round(latest['Close'], 2),
            "change": round(change, 2),
            "change_percent": round(change_pct, 2),
            "volume": int(latest['Volume']),
            "open": round(latest['Open'], 2) if not pd.isna(latest['Open']) else round(latest['Close'], 2),
            "high": round(latest['High'], 2) if not pd.isna(latest['High']) else round(latest['Close'], 2),
            "low": round(latest['Low'], 2) if not pd.isna(latest['Low']) else round(latest['Close'], 2),
            "previous_close": round(prev_close, 2),
            "timestamp": datetime.now().isoformat(),
            "source": "Yahoo Finance"
        }
        
        # 保存缓存
        with open(cache_file, 'w') as f:
            json.dump(result, f, indent=2)
        
        return result
        
    except ImportError:
        print("错误: yfinance 未安装")
        print("请运行: pip3 install yfinance")
        return None
    except Exception as e:
        print(f"错误: {e}")
        return None

def main():
    if len(sys.argv) < 2:
        print("用法: stock-quote-yf.py <股票代码>")
        print("示例: stock-quote-yf.py NIO")
        sys.exit(1)
    
    symbol = sys.argv[1].upper()
    
    print(f"正在查询 {symbol} 行情 (Yahoo Finance)...")
    print("")
    
    data = get_stock_quote(symbol)
    
    if not data:
        sys.exit(1)
    
    # 格式化输出
    print("=" * 40)
    print(f"股票: {data['symbol']}")
    print(f"价格: ${data['price']}")
    
    change_emoji = "🟢" if data['change'] >= 0 else "🔴"
    print(f"涨跌: {change_emoji} {data['change']:+} ({data['change_percent']:+.2f}%)")
    print(f"成交量: {data['volume']:,}")
    print(f"昨收: ${data['previous_close']}")
    print(f"最高: ${data['high']}")
    print(f"最低: ${data['low']}")
    print(f"时间: {data['timestamp'][:19]}")
    print(f"来源: {data['source']}")
    print("=" * 40)
    print("")
    
    # JSON输出
    print("完整数据:")
    print(json.dumps(data, indent=2))

if __name__ == "__main__":
    # 处理 pandas 警告
    import warnings
    warnings.filterwarnings('ignore')
    
    try:
        import pandas as pd
    except ImportError:
        print("错误: pandas 未安装")
        print("请运行: pip3 install pandas")
        sys.exit(1)
    
    main()
