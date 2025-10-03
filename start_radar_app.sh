#!/bin/bash
# 毫米波雷达上位机快速启动脚本 (Linux/macOS)
# 此脚本用于快速启动毫米波雷达上位机应用

echo "========================================"
echo "    毫米波雷达上位机 v1.0"
echo "========================================"
echo

# 检查MATLAB是否安装
if ! command -v matlab &> /dev/null; then
    echo "错误: 未找到MATLAB，请确保MATLAB已安装并添加到PATH"
    exit 1
fi

echo "正在启动MATLAB..."
echo

# 获取脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 启动MATLAB并运行应用
matlab -nosplash -nodesktop -r "cd('$SCRIPT_DIR'); runRadarApp; pause;"

echo
echo "应用已关闭"