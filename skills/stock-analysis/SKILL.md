---
name: stock-analysis
description: |
  投资档案库 - 长期数据归档与深度笔记管理。
  
  职责边界：
  - ✅ 持仓数据归档（正股、期权历史记录）
  - ✅ 深度分析报告存档（Markdown格式）
  - ✅ 投资策略文档化（Covered Call计划、复盘记录）
  - ✅ 新闻事件跟踪（重大事件时间线）
  - ❌ 不处理实时行情（由stock-analysis-pro负责）
  - ❌ 不生成技术分析（由Stock-Analysis-Skill负责）
  
  数据来源：接收stock-analysis-pro和Stock-Analysis-Skill的输出，进行长期归档。
---

# 投资档案库 (Stock-Analysis)

> **定位**：分层协作架构中的数据层（Layer 1）
> **职责**：长期数据归档、深度笔记管理、策略文档化
> **数据来源**：接收Layer 2和Layer 3的输出进行归档

---

## 📁 目录结构

```
stocks/
├── shared/                      # 共享数据（由其他技能写入）
│   ├── holdings.json           # 当前持仓（stock-analysis-pro维护）
│   ├── options.csv             # 期权记录（stock-analysis-pro维护）
│   └── alerts.json             # 监控警报（iv-monitor维护）
│
└── NIO/                        # 个股档案目录
    ├── README.md               # 投资逻辑总览
    ├── profile.md              # 公司基本面档案
    ├── strategy/               # 策略文档
    │   ├── covered-call-plan.md
    │   └── put-management.md
    ├── analysis/               # 深度分析报告（从Stock-Analysis-Skill归档）
    │   ├── 2026-03-05-决策看板.md
    │   └── 2026-03-10-财报后策略.md
    ├── decisions/              # 交易决策记录
    │   ├── 2026-03-05-启动covered-call.md
    │   └── 2026-05-16-put行权处理.md
    ├── reviews/                # 定期复盘
    │   ├── 周报-2026-W10.md
    │   ├── 月报-2026-03.md
    │   └── 季报-2026-Q1.md
    └── events/                 # 重大事件
        ├── 2026-03-10-财报发布.md
        └── 2026-05-16-期权到期.md
```

---

## 🔄 与其他技能的协作

### 从 stock-analysis-pro 接收
- 定时推送的持仓简报 → 归档到 `reviews/`
- IV监控警报 → 记录到 `events/`
- 持仓变动通知 → 更新 `shared/holdings.json`

### 从 Stock-Analysis-Skill 接收
- 技术分析报告 → 归档到 `analysis/`
- 决策看板 → 保存为Markdown并跟踪执行
- 策略建议 → 文档化到 `strategy/`

### 向其他技能提供
- 历史持仓数据查询
- 过往策略执行记录
- 长期趋势分析素材

---

## 📝 使用场景

| 场景 | 操作 | 示例 |
|------|------|------|
| 查看历史分析 | 读取 `analysis/` 目录 | 查看3月10日的决策看板 |
| 记录交易决策 | 创建 `decisions/` 文件 | 记录为什么卖某张期权 |
| 定期复盘 | 创建 `reviews/` 文件 | 周报、月报、季报 |
| 跟踪策略执行 | 更新 `strategy/` 文档 | Covered Call执行情况 |

---

## 📊 数据格式标准

### shared/holdings.json（只读，由pro版维护）
```json
{
  "symbol": "NIO",
  "last_updated": "2026-03-05T16:00:00Z",
  "source": "stock-analysis-pro",
  "shares": 1000,
  "cost_basis": 5.00,
  "current_price": 5.00,
  "market_value": 72224.00,
  "unrealized_pnl": 55.24,
  "options": [
    {"type": "PUT", "strike": 7.0, "expiry": "2026-05-16", "quantity": -70}
  ]
}
```

### analysis/报告模板
```markdown
# [来源] 决策看板 - 2026-03-05

**来源技能**: Stock-Analysis-Skill  
**归档时间**: 2026-03-05 16:00  
**关联策略**: covered-call-plan.md

## 原始分析内容
[从Stock-Analysis-Skill复制]

## 后续跟踪
- [ ] 3月10日财报后重新评估
- [ ] IV 70-80%时启动Covered Call

## 执行记录
- 2026-03-12: [待填写]
```

---

## ⚠️ 职责边界声明

**本技能不负责**：
- ❌ 实时行情获取 → 请使用 `stock-analysis-pro`
- ❌ 技术分析计算 → 请使用 `Stock-Analysis-Skill`
- ❌ 买卖信号生成 → 请使用 `Stock-Analysis-Skill`
- ❌ 定时推送 → 请使用 `stock-analysis-pro`

**本技能专注于**：
- ✅ 长期数据沉淀
- ✅ 决策过程记录
- ✅ 策略执行跟踪
- ✅ 历史复盘归档

---

*这是分层协作架构的数据层，与stock-analysis-pro（监控层）、Stock-Analysis-Skill（决策层）协同工作。*
