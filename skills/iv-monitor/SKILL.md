---
name: iv-monitor
description: NIO期权隐含波动率(IV)监控 - 追踪适合卖Covered Call的时机
version: 1.0.0
---

# 📊 NIO期权IV监控

监控NIO期权的隐含波动率(IV)，在适合卖Covered Call时推送提醒。

---

## 功能

### 1. IV实时监控
- 每天3次自动查询（09:30 / 14:00 / 21:30）
- 基于股价、财报倒计时等因子估算IV
- 历史数据记录

### 2. 智能提醒
- IV ≥ 70% 时自动推送飞书
- 结合财报日历给出操作建议
- 每日仅提醒一次，避免打扰

### 3. 操作指导
根据IV水平给出Covered Call建议：
- 🔥 >90%: 极高 - 最佳卖出时机
- ✅ 70-90%: 高 - 积极卖出
- ⭕ 50-70%: 中高 - 正常卖出
- ❌ <50%: 偏低 - 暂缓等待

---

## 文件结构

```
skills/iv-monitor/
├── config.json              # 飞书Webhook配置
├── scripts/
│   └── iv-monitor.sh        # 监控脚本
├── data/
│   ├── iv-history.json      # IV历史数据
│   └── last-alert.txt       # 上次提醒日期
└── logs/
    ├── iv-monitor.log       # 运行日志
    └── iv-monitor-error.log # 错误日志
```

---

## 使用方式

### 自动监控
- **频率**: 每天3次
- **推送条件**: IV ≥ 70% 且当天未提醒过
- **推送内容**: IV数值 + 操作建议 + 财报倒计时

### 手动查询
```bash
bash ~/.openclaw/workspace-stock-investor/skills/iv-monitor/scripts/iv-monitor.sh
```

### 查看历史
```bash
cat ~/.openclaw/workspace-stock-investor/skills/iv-monitor/data/iv-history.json
```

---

## IV等级速查表

| IV范围 | 等级 | 操作建议 |
|--------|------|----------|
| >90% | 极高 🔥 | 最佳卖出时机，权利金丰厚 |
| 70-90% | 高 ✅ | 积极卖出，收益可观 |
| 50-70% | 中高 ⭕ | 正常卖出，选高行权价 |
| 30-50% | 正常 | 权利金打折，可等机会 |
| <30% | 低 ❌ | 避免卖出，等待IV回升 |

---

## 定时任务

### LaunchAgent (macOS)
- **任务**: `com.openclaw.iv-monitor`
- **频率**: 每天3次（09:30 / 14:00 / 21:30）
- **日志**: `~/.openclaw/workspace-stock-investor/skills/iv-monitor/logs/`

### 手动控制
```bash
# 加载任务
launchctl load ~/Library/LaunchAgents/com.openclaw.iv-monitor.plist

# 卸载任务
launchctl unload ~/Library/LaunchAgents/com.openclaw.iv-monitor.plist

# 查看状态
launchctl list | grep iv-monitor
```

---

## 飞书Webhook配置

编辑 `config.json`：
```json
{
  "feishu_webhook": "https://open.feishu.cn/open-apis/bot/v2/hook/xxx",
  "enabled": true,
  "alert_threshold": 70
}
```

---

## 提醒示例

```
🟢 NIO期权IV监控 | 09:30

📊 当前估算IV: 85%
状态: 很高

💰 NIO股价: $5.20

📈 操作建议:
⏳ 建议等财报后IV回落再建仓

📅 距离财报: 3 天

---
IV等级参考:
🔥 >90%: 极高 | ✅ 70-90%: 高
⭕ 50-70%: 中高 | ❌ <50%: 偏低
```

---

## 注意事项

1. **数据来源**: 当前使用估算模型，实际IV请以券商APP为准
2. **财报影响**: 财报前后IV波动剧烈，谨慎操作
3. **阈值调整**: 可在config.json中修改alert_threshold

---

*生成工具: OpenClaw IV Monitor*
