---
name: stock-analysis-pro
description: 股票分析增强版 - 支持实时行情、财报日历、技术分析图表、自动报告生成、飞书推送。专为美股/A股投资设计。
version: 1.0.0
author: OpenClaw
---

# 📈 股票分析增强版 (Stock Analysis Pro)

## 功能概览

| 功能模块 | 状态 | 说明 |
|---------|------|------|
| 实时行情 | ✅ | Alpha Vantage API，支持美股/港股 |
| 技术分析图表 | ✅ | ASCII K线图 + JSON数据 |
| 财报日历 | ✅ | 财报提醒、历史数据、倒计时 |
| 自动报告 | ✅ | 日报、周报、财报专题 |
| 飞书推送 | ✅ | 股价异动、财报提醒、报告推送 |
| 定时任务 | ✅ | 自动检查、定时报告 |

---

## 快速开始

### 1. 初始化
```bash
cd ~/.openclaw/workspace
bash skills/stock-analysis-pro/scripts/stock-init.sh
```

### 2. 配置持仓
编辑 `stocks/portfolio.json`：
```json
{
  "holdings": [
    {
      "symbol": "NIO",
      "name": "蔚来",
      "shares": 1000,
      "cost_basis": 4.88,
      "market": "NYSE"
    }
  ],
  "earnings_calendar": [
    {
      "symbol": "NIO",
      "date": "2026-03-10",
      "expected_eps": -3.37
    }
  ]
}
```

---

## 核心功能

### 📊 1. 实时行情查询

**命令行：**
```bash
# 查询单个股票
stock-quote NIO

# 在飞书中
查询 NIO 股价
```

**输出示例：**
```
股票: NIO
价格: $4.59
涨跌: -0.13 (-2.75%)
成交量: 48,164,210
```

---

### 📈 2. 技术分析图表

**命令行：**
```bash
# 生成30天K线图
python3 skills/stock-analysis-pro/scripts/stock-chart.py NIO 30
```

**飞书快捷指令：**
```
生成 NIO 30天图表
查看蔚来K线
```

**包含指标：**
- K线形态（●收盘价 ○开盘价）
- MA5 / MA10 / MA20 / MA60
- RSI指标
- 支撑/阻力位

---

### 📅 3. 财报日历

**添加财报提醒：**
```bash
python3 skills/stock-analysis-pro/scripts/earnings-calendar-pro.py add NIO 2026-03-10 -3.37
```

**查看财报日历：**
```bash
# 列出所有
python3 skills/stock-analysis-pro/scripts/earnings-calendar-pro.py list

# 查看近期（7天内）
python3 skills/stock-analysis-pro/scripts/earnings-calendar-pro.py upcoming

# 生成财报报告
python3 skills/stock-analysis-pro/scripts/earnings-calendar-pro.py report
```

**飞书快捷指令：**
```
财报日历
NIO什么时候发财报
```

---

### 📄 4. 自动报告

**生成日报：**
```bash
python3 skills/stock-analysis-pro/scripts/stock-report-pro.py daily
```

**生成周报：**
```bash
python3 skills/stock-analysis-pro/scripts/stock-report-pro.py weekly
```

**财报复盘：**
```bash
python3 skills/stock-analysis-pro/scripts/stock-report-pro.py earnings-post NIO -3.5 "股价涨5%"
```

**飞书快捷指令：**
```
生成今日收盘报告
本周盈亏如何
```

---

### 📱 5. 飞书推送

**测试推送：**
```bash
python3 skills/stock-analysis-pro/scripts/feishu-stock-alert.py test
```

**推送股价提醒：**
```bash
python3 skills/stock-analysis-pro/scripts/feishu-stock-alert.py price NIO 4.61 -0.13 -2.75
```

**推送财报提醒：**
```bash
python3 skills/stock-analysis-pro/scripts/feishu-stock-alert.py earnings NIO 2026-03-10 6
```

**飞书快捷指令：**
```
推送股价提醒
发送财报通知
```

---

## 定时任务配置

### 方式1：使用Cron

```bash
# 编辑crontab
crontab -e

# 每小时检查一次股价异动
0 * * * * /bin/bash ~/.openclaw/workspace-stock-investor/skills/stock-analysis-pro/scripts/stock-alert-check.sh >> ~/.openclaw/workspace/stocks/alert.log 2>&1

# 美股收盘后生成日报（北京时间次日5:00）
0 5 * * 2-6 /usr/bin/python3 ~/.openclaw/workspace-stock-investor/skills/stock-analysis-pro/scripts/stock-report-pro.py daily

# 每周五收盘后生成周报（北京时间周六5:00）
0 5 * * 6 /usr/bin/python3 ~/.openclaw/workspace-stock-investor/skills/stock-analysis-pro/scripts/stock-report-pro.py weekly
```

### 方式2：使用OpenClaw内置定时器

在飞书中发送：
```
设置定时任务：每天早上9点推送持仓摘要
```

---

## 文件结构

```
stocks/
├── portfolio.json              # 持仓配置
├── 市场数据/
│   ├── quotes/                # 行情缓存
│   ├── technical/             # 技术指标数据
│   └── alerts/                # 提醒记录
├── 财报日历/
│   └── earnings-data.json     # 财报数据
├── 图表输出/
│   └── charts/                # 生成的图表
└── 自动报告/
    ├── daily/                 # 日报
    ├── weekly/                # 周报
    └── earnings/              # 财报专题
```

---

## API限制说明

**Alpha Vantage免费版：**
- 每天最多25次API调用
- 每分钟最多5次调用
- 数据延迟：无延迟

**使用建议：**
- 行情数据自动缓存5分钟
- 财报数据自动缓存7天
- 合理安排查询频率

---

## 常见问题

### Q: 如何添加新的持仓？
A: 编辑 `stocks/portfolio.json`，在 `holdings` 数组中添加新股票

### Q: 飞书推送不工作？
A: 检查 `skills/stock-analysis-pro/config.json` 中的 `feishu_webhook` 是否配置正确

### Q: 图表生成失败？
A: 检查网络连接和API密钥，查看 `~/.openclaw/workspace/stocks/市场数据/` 目录权限

### Q: 如何修改提醒阈值？
A: 编辑 `stock-alert-check.sh` 中的 `ALERT_THRESHOLD` 变量

---

## 更新日志

### v1.0.0 (2026-03-04)
- ✅ 初始版本发布
- ✅ 实时行情查询
- ✅ 技术分析图表
- ✅ 财报日历管理
- ✅ 自动报告生成
- ✅ 飞书推送集成

---

*Created by OpenClaw*
*For 艾老师 - 股票投资助手*
