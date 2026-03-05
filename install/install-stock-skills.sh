#!/bin/bash
# install-stock-skills.sh - 股票投资技能一键安装脚本（清理版 - 无个人数据）
# 用法: curl -fsSL https://raw.githubusercontent.com/yourname/openclaw-stock-skills/main/install/install-stock-skills.sh | bash

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 配置
REPO_URL="https://github.com/yourname/openclaw-stock-skills"
RAW_URL="https://raw.githubusercontent.com/yourname/openclaw-stock-skills/main"
WORKSPACE="${OPENCLAW_WORKSPACE:-$HOME/.openclaw/workspace}"
SKILLS_DIR="$WORKSPACE/skills"

echo -e "${GREEN}🚀 OpenClaw 股票投资技能包安装器${NC}"
echo ""

# 检查OpenClaw环境
if [ ! -d "$WORKSPACE" ]; then
    echo -e "${RED}❌ 错误: 未找到OpenClaw工作目录${NC}"
    echo "请确认OpenClaw已正确安装"
    exit 1
fi

echo -e "${GREEN}✓${NC} 检测到OpenClaw工作目录: $WORKSPACE"

# 创建技能目录
mkdir -p "$SKILLS_DIR"

# 安装函数
install_skill() {
    local skill_name=$1
    local skill_dir="$SKILLS_DIR/$skill_name"
    
    echo ""
    echo -e "${YELLOW}📦 安装 $skill_name...${NC}"
    
    # 备份已存在的技能
    if [ -d "$skill_dir" ]; then
        local backup_name="${skill_name}.backup.$(date +%Y%m%d%H%M%S)"
        mv "$skill_dir" "$SKILLS_DIR/$backup_name"
        echo "  已备份旧版本到: $backup_name"
    fi
    
    # 下载并解压
    local temp_dir=$(mktemp -d)
    curl -fsSL "$RAW_URL/skills/$skill_name.tar.gz" -o "$temp_dir/$skill_name.tar.gz" 2>/dev/null || {
        echo -e "${RED}  ❌ 下载失败，尝试git clone...${NC}"
        git clone --depth 1 "$REPO_URL" "$temp_dir/repo" 2>/dev/null || {
            echo -e "${RED}  ❌ 安装失败${NC}"
            rm -rf "$temp_dir"
            return 1
        }
        cp -r "$temp_dir/repo/skills/$skill_name" "$skill_dir"
        rm -rf "$temp_dir"
        echo -e "${GREEN}  ✓${NC} $skill_name 安装完成"
        return 0
    }
    
    # 解压
    tar -xzf "$temp_dir/$skill_name.tar.gz" -C "$SKILLS_DIR"
    rm -rf "$temp_dir"
    
    echo -e "${GREEN}  ✓${NC} $skill_name 安装完成"
}

# 安装4个核心技能
echo ""
echo "开始安装4个股票投资技能..."

install_skill "stock-analysis"
install_skill "stock-analysis-pro"
install_skill "Stock-Analysis-Skill"
install_skill "iv-monitor"

# 创建启动器
echo ""
echo -e "${YELLOW}🔧 创建快捷命令...${NC}"

# 添加到.zshrc或.bashrc
SHELL_RC="$HOME/.zshrc"
[ ! -f "$SHELL_RC" ] && SHELL_RC="$HOME/.bashrc"

if ! grep -q "stock-analysis-pro.sh" "$SHELL_RC" 2>/dev/null; then
    cat >> "$SHELL_RC" <> /dev/null
echo -e "${GREEN}  ✓${NC} 快捷命令已添加到 $(basename $SHELL_RC)"
fi

# ========== 创建模板配置文件（清理个人数据）==========
echo ""
echo -e "${YELLOW}📝 创建模板配置文件...${NC}"

# 创建目录结构
mkdir -p "$WORKSPACE/stocks/NIO/analysis"
mkdir -p "$WORKSPACE/stocks/NIO/strategy"
mkdir -p "$WORKSPACE/stocks/NIO/reviews"
mkdir -p "$WORKSPACE/skills/stock-analysis-pro/shared-data"
mkdir -p "$WORKSPACE/skills/stock-analysis-pro/logs"

# 创建模板持仓数据（使用占位符，不含真实数据）
cat > "$WORKSPACE/skills/stock-analysis-pro/shared-data/holdings.json.template" << 'EOF'
{
  "_注释": "请复制此文件为holdings.json并填入你的实际数据",
  "portfolio": {
    "total_assets": 0.0,
    "available_cash": 0.0,
    "unrealized_pnl": 0.0,
    "last_updated": "2026-01-01T00:00:00"
  },
  "holdings": [
    {
      "symbol": "YOUR_STOCK",
      "name": "你的股票名称",
      "shares": 0,
      "cost_basis": 0.0,
      "current_price": 0.0,
      "market_value": 0.0,
      "unrealized_pnl": 0.0
    }
  ],
  "options": [
    {
      "_注释": "如果没有期权持仓，删除此数组",
      "type": "PUT",
      "strike": 0.0,
      "expiry": "2026-12-31",
      "contracts": 0,
      "entry_price": 0.0,
      "current_price": 0.0,
      "unrealized_pnl": 0.0
    }
  ]
}
EOF

# 创建配置模板
cat > "$WORKSPACE/skills/stock-analysis-pro/config.json.template" << 'EOF'
{
  "_注释": "请复制此文件为config.json并填入你的实际配置",
  "feishu_webhook": "https://open.feishu.cn/open-apis/bot/v2/hook/YOUR_WEBHOOK_TOKEN",
  "keyword": "🟢",
  "watchlist": ["NIO", "TSLA", "AAPL"]
}
EOF

# 创建示例持仓数据（演示用，非真实数据）
cat > "$WORKSPACE/skills/stock-analysis-pro/shared-data/holdings.json" << 'EOF'
{
  "_注释": "⚠️ 这是示例数据！请修改为你的实际持仓",
  "portfolio": {
    "total_assets": 100000.00,
    "available_cash": 50000.00,
    "unrealized_pnl": 0.00,
    "last_updated": "2026-01-01T00:00:00"
  },
  "holdings": [
    {
      "symbol": "NIO",
      "name": "蔚来",
      "shares": 1000,
      "cost_basis": 5.00,
      "current_price": 5.00,
      "market_value": 5000.00,
      "unrealized_pnl": 0.00
    }
  ],
  "options": []
}
EOF

# 创建空的飞书配置（需要用户自行填写）
cat > "$WORKSPACE/skills/stock-analysis-pro/config.json" << 'EOF'
{
  "_注释": "⚠️ 请修改此文件，填入你的飞书Webhook",
  "feishu_webhook": "",
  "keyword": "🟢",
  "watchlist": ["NIO"]
}
EOF

echo -e "${GREEN}  ✓${NC} 模板配置已创建"

# ========== 创建首次配置向导 ==========
cat > "$WORKSPACE/skills/stock-analysis-pro/scripts/setup-wizard.sh" << 'EOF'
#!/bin/bash
# setup-wizard.sh - 首次配置向导

WORKSPACE="$HOME/.openclaw/workspace"
CONFIG_DIR="$WORKSPACE/skills/stock-analysis-pro"

echo "🚀 股票投资技能包 - 首次配置向导"
echo ""

# 检查配置
if [ ! -f "$CONFIG_DIR/config.json" ]; then
    echo "❌ 配置文件不存在"
    exit 1
fi

echo "📋 配置检查清单："
echo ""

# 检查飞书Webhook
WEBHOOK=$(grep '"feishu_webhook"' "$CONFIG_DIR/config.json" | cut -d'"' -f4)
if [ -z "$WEBHOOK" ] || [ "$WEBHOOK" = "" ]; then
    echo "  ❌ 飞书Webhook未配置"
    echo ""
    echo "  配置步骤："
    echo "  1. 在飞书群中添加自定义机器人"
    echo "  2. 复制Webhook地址"
    echo "  3. 编辑: $CONFIG_DIR/config.json"
    echo "  4. 填入你的Webhook地址"
else
    echo "  ✅ 飞书Webhook已配置"
fi

echo ""

# 检查持仓数据
if [ -f "$CONFIG_DIR/shared-data/holdings.json" ]; then
    SYMBOL=$(grep '"symbol"' "$CONFIG_DIR/shared-data/holdings.json" | head -1 | cut -d'"' -f4)
    if [ "$SYMBOL" = "NIO" ]; then
        echo "  ⚠️  持仓数据是示例数据，请修改为你的实际持仓"
        echo "  编辑: $CONFIG_DIR/shared-data/holdings.json"
    else
        echo "  ✅ 持仓数据已配置"
    fi
fi

echo ""
echo "💡 完成后运行: invest help"
EOF
chmod +x "$WORKSPACE/skills/stock-analysis-pro/scripts/setup-wizard.sh"

echo -e "${GREEN}  ✓${NC} 配置向导已创建"

# 完成
echo ""
echo -e "${GREEN}🎉 安装完成！${NC}"
echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${YELLOW}⚠️  重要：请完成以下配置步骤${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "1️⃣  配置飞书Webhook（用于接收通知）"
echo "    编辑: $WORKSPACE/skills/stock-analysis-pro/config.json"
echo ""
echo "2️⃣  修改持仓数据"
echo "    编辑: $WORKSPACE/skills/stock-analysis-pro/shared-data/holdings.json"
echo ""
echo "3️⃣  加载快捷命令"
echo "    source $SHELL_RC"
echo ""
echo "4️⃣  运行配置向导"
echo "    bash $WORKSPACE/skills/stock-analysis-pro/scripts/setup-wizard.sh"
echo ""
echo "5️⃣  查看帮助"
echo "    invest help"
echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "📚 技能说明:"
echo "  • stock-analysis       - 投资档案管理（Layer 1）"
echo "  • stock-analysis-pro   - 市场监控台（Layer 2）"
echo "  • Stock-Analysis-Skill - 决策参谋部（Layer 3）"
echo "  • iv-monitor           - IV异动监控"
echo ""
echo "📖 详细文档: https://github.com/yourname/openclaw-stock-skills"
