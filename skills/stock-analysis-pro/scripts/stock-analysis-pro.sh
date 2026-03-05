#!/bin/bash
# stock-analysis-pro.sh - 市场监控台统一入口
# 整合 3.1-3.5 所有功能

WORKSPACE="$HOME/.openclaw/workspace"
SCRIPT_DIR="$WORKSPACE/skills/stock-analysis-pro/scripts"

show_help() {
    cat << EOF
市场监控台 - 统一入口

使用方法:
    stock-analysis-pro [命令] [参数]

命令:
    monitor          运行持仓监控（3.3）
    weekly-report    生成周报（3.4）
    strategy-check   检查策略进度（3.5）
    strategy-update  更新策略执行（3.5）
    alert-test       测试提醒发送
    help             显示帮助

示例:
    stock-analysis-pro monitor              # 手动运行持仓监控
    stock-analysis-pro weekly-report        # 生成周报
    stock-analysis-pro strategy-update covered-call execute 40 0.60

EOF
}

case "$1" in
    "monitor")
        bash "$SCRIPT_DIR/holdings-monitor.sh"
        ;;
    "weekly-report"|"周报")
        bash "$SCRIPT_DIR/weekly-report.sh"
        ;;
    "strategy-check"|"策略检查")
        bash "$SCRIPT_DIR/strategy-tracker.sh"
        ;;
    "strategy-update"|"策略更新")
        shift
        bash "$SCRIPT_DIR/update-strategy.sh" "$@"
        ;;
    "alert-test"|"提醒测试")
        bash "$SCRIPT_DIR/alert-generator.sh" "test" "NIO" "4.88" "5" "100" "100"
        ;;
    "help"|"-h"|"--help")
        show_help
        ;;
    *)
        echo "未知命令: $1"
        show_help
        exit 1
        ;;
esac
