---
name: stock-analysis-pro
description: |
  市场监控台 - 实时数据获取与定时推送。
  
  职责边界：
  - ✅ 实时行情获取（美股、A股、港股）
  - ✅ 定时简报推送（06:00每日复盘、09:00晨报）
  - ✅ 监控警报（IV监控、价格异动、持仓变动）
  - ✅ 持仓变动自动提醒（价格涨跌>5%、盈亏变动>$1000）
  - ✅ 周报自动生成（每周日18:00）
  - ✅ 策略执行跟踪（每周一检查进度）
  - ✅ 持仓数据维护（同步到共享数据层）
  - ❌ 不生成深度分析（由Stock-Analysis-Skill负责）
  - ❌ 不存储历史档案（由stock-analysis负责）
  
  数据流向：实时获取 → 共享数据层 → 推送给用户
---

# 市场监控台 (Stock-Analysis-Pro)

> **定位**：分层协作架构中的监控层（Layer 2）
> **职责**：实时数据获取、定时简报推送、监控警报
> **数据流向**：实时获取 → 共享数据层 → 推送给用户

---

## 📡 核心功能

| 功能 | 频率 | 输出目标 |
|------|------|----------|
| 每日复盘 | 06:00 | 飞书推送 + 共享数据层 |
| 晨报简报 | 09:00 | 飞书推送 + 共享数据层 |
| IV监控 | 09:30/14:00/21:30 | 飞书警报 + 共享数据层 |
| 持仓变动提醒 | 每15分钟 | 价格涨跌>5%或盈亏变动>$1000时推送 |
| 周报生成 | 每周日18:00 | 自动生成投资周报 |
| **策略执行跟踪** | **每周一09:00** | **检查策略进度并提醒** |
| 持仓更新 | 手动触发 | 共享数据层 |

---

## 📁 目录结构

```
skills/stock-analysis-pro/
├── config.json                # 配置（webhook、持仓信息）
├── cron-jobs/                 # 定时任务脚本
│   ├── morning-review.sh      # 06:00复盘
│   └── market-brief.sh        # 09:00晨报
├── scripts/
│   ├── stock-quote.sh         # 实时行情查询
│   ├── portfolio-update.sh    # 持仓更新
│   ├── holdings-monitor.sh    # 持仓变动监控（3.3新增）
│   ├── alert-generator.sh     # 提醒生成器（3.3新增）
│   ├── weekly-report.sh       # 周报生成（3.4新增）
│   ├── strategy-tracker.sh    # 策略跟踪（3.5新增）
│   └── update-strategy.sh     # 策略更新（3.5新增）
├── shared-data/               # 共享数据写入
│   ├── holdings.json          # 当前持仓（其他技能只读）
│   └── holdings.last.json     # 历史持仓（3.3新增）
└── logs/                      # 执行日志
```

---

## 🔄 与其他技能的协作

### 向 stock-analysis 提供
- 每日复盘简报 → 归档到 `stocks/NIO/reviews/`
- IV监控警报 → 记录到 `stocks/NIO/events/`
- 策略执行记录 → 更新 `stocks/NIO/strategy/`

### 向 Stock-Analysis-Skill 提供
- 当前持仓数据（通过shared-data/holdings.json）
- 实时价格数据（供分析时使用）
- 策略执行进度（供决策参考）

### 从用户接收
- 持仓截图 → 解析并更新shared-data
- 指令"查看持仓" → 查询shared-data并展示
- 策略执行确认 → 更新策略执行记录

---

## 🎯 使用场景

| 场景 | 触发方式 | 响应 |
|------|----------|------|
| 早晨看简报 | 自动 06:00/09:00 | 飞书推送持仓盈亏 |
| IV高位提醒 | 自动 09:30/14:00/21:30 | 飞书推送IV状态+操作建议 |
| 持仓异动提醒 | 自动 每15分钟 | 价格/盈亏异常时推送 |
| 周报生成 | 自动 每周日18:00 | 生成并推送投资周报 |
| **策略进度提醒** | **自动 每周一09:00** | **检查Covered Call/PUT管理进度** |
| 记录策略执行 | 指令更新 | 更新策略执行记录 |
| 查实时行情 | 指令 "NIO" 或 "查看行情" | 返回当前价格+涨跌 |
| 更新持仓 | 上传截图 | 解析并更新数据 |
| 查当前持仓 | 指令 "查看持仓" | 展示shared-data数据 |

---

## 📊 共享数据格式

### shared-data/holdings.json（本技能维护，其他技能只读）
```json
{
  "last_updated": "2026-03-05T16:00:00Z",
  "updated_by": "stock-analysis-pro",
  "portfolio": {
    "total_value": 100000.00,
    "unrealized_pnl": -6066.74,
    "available_cash": 50000.00
  },
  "holdings": [
    {
      "symbol": "NIO",
      "name": "蔚来",
      "market": "US",
      "shares": 1000,
      "cost_basis": 5.00,
      "current_price": 5.00,
      "market_value": 72224.00,
      "unrealized_pnl": 55.24,
      "pnl_pct": 0.08
    }
  ],
  "options": [
    {
      "symbol": "NIO",
      "type": "PUT",
      "strike": 7.0,
      "expiry": "2026-05-16",
      "quantity": -70,
      "entry_price": 1.85,
      "current_price": 2.59,
      "unrealized_pnl": -5176.81
    }
  ]
}
```

---

## 🎯 策略执行跟踪功能（3.5）

### 功能说明
自动跟踪Covered Call、PUT管理等策略的执行进度，定期提醒。

### 跟踪内容
| 策略 | 检查项 | 提醒条件 |
|------|--------|----------|
| Covered Call | 本月执行数量 | 月中完成度<50%时提醒 |
| PUT管理 | 到期倒计时 | 剩余30天内每周提醒 |

### 使用方式
```bash
# 记录策略执行
bash ~/.openclaw/workspace-stock-investor/skills/stock-analysis-pro/scripts/update-strategy.sh covered-call execute 40 0.60

# 手动检查策略进度
bash ~/.openclaw/workspace-stock-investor/skills/stock-analysis-pro/scripts/strategy-tracker.sh
```

---

## ⚠️ 职责边界声明

**本技能不负责**：
- ❌ 技术分析（MA/MACD/RSI计算） → 请使用 `Stock-Analysis-Skill`
- ❌ 买卖信号生成 → 请使用 `Stock-Analysis-Skill`
- ❌ 深度研报撰写 → 请使用 `Stock-Analysis-Skill`
- ❌ 历史数据归档 → 由stock-analysis自动处理

**本技能专注于**：
- ✅ 实时数据获取与同步
- ✅ 定时推送与监控
- ✅ 数据标准化与共享
- ✅ 策略执行跟踪
- ✅ 快速查询响应

---

## 🔌 集成接口

### 读取持仓数据（供其他技能使用）
```python
import json

with open('shared-data/holdings.json') as f:
    data = json.load(f)
    
shares = data['holdings'][0]['shares']
current_price = data['holdings'][0]['current_price']
```

### 写入持仓数据（本技能专用）
```bash
# 更新持仓
./scripts/portfolio-update.sh --image /path/to/screenshot.png

# 更新后自动写入shared-data/holdings.json
```

### 更新策略执行（本技能专用）
```bash
# 记录Covered Call执行
./scripts/update-strategy.sh covered-call execute 40 0.60

# 记录PUT管理操作
./scripts/update-strategy.sh put-management update 35 2.0
```

---

## 📱 飞书交互指令

| 指令 | 功能 |
|------|------|
| `查看持仓` | 读取shared-data展示当前持仓 |
| `查看行情` | 获取实时行情 |
| `NIO` / `蔚来` | 查询NIO实时价格 |
| `ai` | 查看AI状态（status-monitor） |

---

*这是分层协作架构的监控层，与stock-analysis（数据层）、Stock-Analysis-Skill（决策层）协同工作。*
