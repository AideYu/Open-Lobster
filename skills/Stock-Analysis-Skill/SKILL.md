---
name: stock-analysis-skill
description: |
  决策参谋部 - 深度技术分析与策略生成。
  
  职责边界：
  - ✅ 完整技术分析（MA/MACD/RSI/量能/乖离率/支撑）
  - ✅ 100分综合评分系统
  - ✅ AI决策看板生成（信号+目标价+止损）
  - ✅ 新闻检索与消息面分析（Tavily / SerpAPI / Claude 内置搜索兜底）
  - ✅ 策略建议（Covered Call时机、期权操作）
  - ✅ 分析报告自动归档（保存到stocks/NIO/analysis/）
  - ❌ 不维护实时数据（读取stock-analysis-pro的共享数据）
  
  数据来源：读取共享数据层的持仓信息，结合实时API生成分析。
  数据输出：生成决策看板，自动归档到Layer 1。
---

# 决策参谋部 (Stock-Analysis-Skill)

> **定位**：分层协作架构中的决策层（Layer 3）
> **职责**：深度技术分析、100分评分、AI决策看板、策略生成
> **数据来源**：读取Layer 2共享数据 + 实时API计算
> **数据输出**：决策看板 → 自动归档到Layer 1

---

## 🎯 核心能力

| 能力 | 说明 | 输出 |
|------|------|------|
| **100分评分系统** | 6维度综合评分（趋势30/乖离20/量能15/MACD15/RSI10/支撑10） | 总分+细分 |
| **完整技术指标** | MA/MACD/RSI/量能/乖离率/支撑位 | 详细数据 |
| **AI决策看板** | 综合技术面+消息面+宏观，生成买卖信号 | Markdown报告 |
| **策略建议** | Covered Call时机、期权操作方案 | 具体参数 |
| **新闻分析** | 通过 Tavily / SerpAPI 检索最新新闻，分析对股价影响 | 新闻摘要 |

---

## 📁 目录结构

```
skills/Stock-Analysis-Skill/
├── SKILL.md                    # 本文件（技能定义）
├── README.md                   # 使用说明（GitHub风格）
├── references/                 # 参考模板
│   ├── stock_data_fetcher.py   # 数据获取脚本
│   ├── analysis-prompt-template.md  # AI分析框架
│   └── output-format-template.md    # 输出格式模板
└── scripts/
    ├── analyze.sh              # 一键分析脚本
    ├── auto-archive.sh         # 自动归档脚本（3.2新增）
    └── archive-hook.sh         # 归档钩子（3.2新增）
```

---

## 📁 自动归档功能（3.2）

### 功能说明
生成决策看板后，自动归档到投资档案系统，便于历史回顾和复盘。

### 归档流程
```
生成决策看板
    ↓
auto-archive.sh
    ↓
保存到 stocks/NIO/analysis/YYYY-MM-DD-决策看板.md
    ↓
更新 stocks/NIO/README.md 分析链接
    ↓
发送飞书归档确认通知
```

### 归档规则
- **每日只归档一次**：同一天多次分析，只保存第一份报告
- **标准命名格式**：`YYYY-MM-DD-决策看板.md`
- **自动更新索引**：README.md 自动添加分析链接
- **飞书通知**：归档完成后发送确认消息

### 归档路径
```
stocks/NIO/
├── README.md                    # 自动更新分析链接
└── analysis/
    ├── 2026-03-05-决策看板.md   # Stock-Analysis-Skill 生成
    ├── 2026-03-05-IV异常分析.md # iv-monitor 生成（3.1）
    └── 2026-03-10-财报后策略.md # 未来生成
```

### 使用钩子手动归档
```bash
# 生成报告后调用归档
bash ~/.openclaw/workspace-stock-investor/skills/Stock-Analysis-Skill/scripts/archive-hook.sh /path/to/report.md
```

---

## 🔄 与其他技能的协作

### 从 stock-analysis-pro 读取
- 当前持仓数据（`../stock-analysis-pro/shared-data/holdings.json`）
- 作为分析的基础数据，不重复获取

### 向 stock-analysis 输出
- 生成的决策看板 → 自动归档到 `stocks/NIO/analysis/`
- 策略建议 → 文档化到 `stocks/NIO/strategy/`

### 触发方式
- 用户指令：「分析下NIO」、「NIO怎么样？」
- 自动触发：IV监控异常时（由iv-monitor调用）

---

## 🎯 使用场景

| 场景 | 用户输入 | 响应 |
|------|----------|------|
| 深度分析 | 「分析下NIO」 | 生成完整决策看板（100分评分+技术指标+策略） |
| 多股对比 | 「分析TSLA,PLTR」 | 生成多只股票对比分析 |
| 策略咨询 | 「财报后怎么操作？」 | 基于当前持仓生成Covered Call方案 |
| 技术分析 | 「NIO技术面怎么样？」 | 输出MA/MACD/RSI详细分析 |
| A股分析 | 「分析600519」 | 支持A股、港股、美股 |

---

## 📊 100分评分系统

### 评分维度

| 维度 | 满分 | 最佳情况 | 最差情况 |
|------|------|----------|----------|
| 趋势（MA排列） | 30 | 强势多头=30 | 强势空头=0 |
| 乖离率 | 20 | 略低于MA5=20 | 远超MA5(>5%)=4 |
| MACD | 15 | 零轴上金叉=15 | 死叉=0 |
| 量能 | 15 | 缩量回调=15 | 放量下跌=0 |
| RSI | 10 | 超卖=10 | 超买=0 |
| 支撑 | 10 | MA5+MA10双支撑=10 | 无支撑=0 |

### 信号映射

| 评分 | 条件 | 信号 |
|------|------|------|
| ≥75 | 多头排列 | 🟢 强烈买入 |
| ≥60 | 多/弱多排列 | 🔵 买入 |
| ≥45 | 任意 | 🟡 持有 |
| ≥30 | 任意 | ⚪ 观望 |
| <30 | 空头排列 | 🔴 强烈卖出 |

---

## 📋 输出格式示例

```markdown
## 2026-03-05 股票决策看板

1 只股票分析完成 | 买入: 0 | 持有: 1 | 卖出: 0

### NIO Inc.(NIO) — ⚪ 观望

| 指标 | 数值 |
|------|------|
| 现价 | $4.88 (+5.45%) |
| 综合评分 | 48/100 |
| 信号 | 观望 |

**技术面**
- 均线: MA5=$4.82 MA10=$4.75 MA20=$4.68 | 多头排列
- MACD: DIF=+0.08 DEA=-0.02 柱=+0.20 | 上穿零轴
- RSI: RSI6=62.5 RSI12=58.3 RSI24=55.2 | 强势
- 量能: 量比 1.35 | 放量上涨
- 乖离率: MA5乖离 +1.24%

**AI 判断**
NIO当前处于短期反弹格局...（分析内容）

**看多因素**
- 股价突破短期均线，形成多头排列
- MACD上穿零轴，短期动能转强

**风险因素**
- 3月10日财报临近，波动率将大幅上升
- PUT $7.0期权存在行权风险

**价格目标**
| 入场价 | 目标价 | 止损价 |
|--------|--------|--------|
| $4.70 | $5.50 (+12.7%) | $4.40 (-9.8%) |

**最新消息**
- 蔚来2025 Q4财报将于3月10日盘前发布...
```

---

## ⚠️ 职责边界声明

**本技能不负责**：
- ❌ 实时数据维护 → 读取stock-analysis-pro的共享数据
- ❌ 定时推送 → 由stock-analysis-pro和iv-monitor负责
- ❌ 历史档案存储 → 分析报告自动归档给stock-analysis
- ❌ 持仓数据更新 → 由stock-analysis-pro负责

**本技能专注于**：
- ✅ 深度技术分析计算
- ✅ 多维度综合评分
- ✅ AI智能决策看板生成
- ✅ 策略建议与风险提示

---

## 🔌 数据接口

### 读取持仓（从Layer 2）
```python
import json

# 读取stock-analysis-pro维护的共享数据
with open('../stock-analysis-pro/shared-data/holdings.json') as f:
    holdings = json.load(f)

shares = holdings['holdings'][0]['shares']
cost_basis = holdings['holdings'][0]['cost_basis']
```

### 输出归档（到Layer 1）
```bash
# 生成分析报告后，自动归档到stock-analysis
./scripts/archive-report.sh --stock NIO --report decision-board-20260305.md

# 归档路径: stocks/NIO/analysis/2026-03-05-决策看板.md
```

---

## 🚀 使用方式

### 飞书指令
| 指令 | 说明 |
|------|------|
| 「分析下NIO」 | 生成NIO完整决策看板 |
| 「NIO怎么样？」 | 同上 |
| 「分析600519」 | 分析A股（贵州茅台） |
| 「分析TSLA,PLTR」 | 批量分析多只股票 |
| 「技术面NIO」 | 侧重技术分析 |

### 自然语言
- 「帮我看看蔚来」
- 「TSLA现在能买吗？」
- 「分析一下持仓」

---

## 📊 与其他技能的对比

| 需求 | stock-analysis-pro | Stock-Analysis-Skill | stock-analysis |
|------|-------------------|---------------------|----------------|
| 查实时价格 | ✅ 快速查询 | ❌ 不直接提供 | ❌ 不处理实时 |
| 看持仓盈亏 | ✅ 展示数据 | ❌ 不处理 | ✅ 历史归档 |
| 技术分析 | ❌ 不计算 | ✅ 100分评分 | ❌ 不计算 |
| 买卖建议 | ❌ 不生成 | ✅ AI决策看板 | ❌ 不生成 |
| 策略方案 | ❌ 不生成 | ✅ Covered Call等 | ✅ 文档化存档 |
| 定期简报 | ✅ 06:00/09:00 | ❌ 不推送 | ✅ 归档存储 |
| 历史回顾 | ❌ 不存储 | ❌ 不存储 | ✅ 档案管理 |

---

*这是分层协作架构的决策层，与stock-analysis（数据层）、stock-analysis-pro（监控层）协同工作。*
