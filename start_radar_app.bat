@echo off
REM 毫米波雷达上位机快速启动脚本 (Windows)
REM 此脚本用于快速启动毫米波雷达上位机应用

echo ========================================
echo    毫米波雷达上位机 v1.0
echo ========================================
echo.

REM 检查MATLAB是否安装
where matlab >nul 2>&1
if %errorlevel% neq 0 (
    echo 错误: 未找到MATLAB，请确保MATLAB已安装并添加到PATH
    pause
    exit /b 1
)

echo 正在启动MATLAB...
echo.

REM 启动MATLAB并运行应用
matlab -nosplash -nodesktop -r "cd('%~dp0'); runRadarApp; pause;"

echo.
echo 应用已关闭
pause