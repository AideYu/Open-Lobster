#!/bin/bash
# iv-monitor-wrapper.sh - IV监控包装脚本
# 先运行监控，然后检查并处理触发

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 1. 运行IV监控
bash "$SCRIPT_DIR/iv-monitor.sh"

# 2. 运行触发处理器（检查是否有IV异常）
bash "$SCRIPT_DIR/iv-trigger-handler.sh"
