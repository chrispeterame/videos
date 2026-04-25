@echo off
chcp 65001 >nul
title Excel学生成绩可视化工具 - 一键启动

echo.
echo ========================================================
echo           🚀 Excel学生成绩可视化工具
echo ========================================================
echo.
echo [信息] 正在启动，请稍候...
echo.

:: 获取当前脚本所在目录
set SCRIPT_DIR=%~dp0

:: 检查便携版Python
if exist "%SCRIPT_DIR%python_portable\python.exe" (
    echo [信息] 检测到便携版Python
    set "PYTHON_EXE=%SCRIPT_DIR%python_portable\python.exe"
    set "PIP_EXE=%SCRIPT_DIR%python_portable\Scripts\pip.exe"
    
    :: 检查虚拟环境
    if exist "%SCRIPT_DIR%venv\Scripts\python.exe" (
        set "PYTHON_EXE=%SCRIPT_DIR%venv\Scripts\python.exe"
        set "PIP_EXE=%SCRIPT_DIR%venv\Scripts\pip.exe"
    )
) else (
    :: 尝试系统Python
    where python >nul 2>&1
    if %errorlevel% equ 0 (
        set "PYTHON_EXE=python"
        set "PIP_EXE=python -m pip"
        
        :: 检查虚拟环境
        if exist "%SCRIPT_DIR%venv\Scripts\python.exe" (
            set "PYTHON_EXE=%SCRIPT_DIR%venv\Scripts\python.exe"
            set "PIP_EXE=%SCRIPT_DIR%venv\Scripts\pip.exe"
        )
    ) else (
        echo.
        echo ========================================================
        echo                    ❌ 未检测到Python
        echo ========================================================
        echo.
        echo [错误] 没有找到Python环境！
        echo.
        echo [解决方案]
        echo 方法1: 运行 "下载便携版Python.bat" 自动下载
        echo 方法2: 手动安装Python并勾选 "Add Python to PATH"
        echo 方法3: 运行 "启动工具.bat" 进行详细诊断
        echo.
        pause
        exit
    )
)

echo [信息] Python路径: %PYTHON_EXE%
echo.

:: 检查关键依赖
echo [信息] 检查依赖...

set DEPS_NEEDED=0

%PYTHON_EXE% -c "import streamlit" >nul 2>&1
if %errorlevel% neq 0 (
    echo [缺失] streamlit
    set DEPS_NEEDED=1
)

%PYTHON_EXE% -c "import pandas" >nul 2>&1
if %errorlevel% neq 0 (
    echo [缺失] pandas
    set DEPS_NEEDED=1
)

%PYTHON_EXE% -c "import openpyxl" >nul 2>&1
if %errorlevel% neq 0 (
    echo [缺失] openpyxl
    set DEPS_NEEDED=1
)

%PYTHON_EXE% -c "import plotly" >nul 2>&1
if %errorlevel% neq 0 (
    echo [缺失] plotly
    set DEPS_NEEDED=1
)

if %DEPS_NEEDED% equ 0 (
    echo [信息] 所有依赖已就绪
    echo.
) else (
    echo.
    echo [信息] 需要安装依赖包，这可能需要几分钟...
    echo.
    
    :: 升级pip
    %PYTHON_EXE% -m pip install --upgrade pip -q 2>nul
    
    :: 安装依赖
    echo [信息] 正在安装 streamlit...
    %PIP_EXE% install streamlit -q 2>nul
    
    echo [信息] 正在安装 pandas...
    %PIP_EXE% install pandas -q 2>nul
    
    echo [信息] 正在安装 openpyxl...
    %PIP_EXE% install openpyxl -q 2>nul
    
    echo [信息] 正在安装 plotly...
    %PIP_EXE% install plotly -q 2>nul
    
    echo [信息] 正在安装 matplotlib...
    %PIP_EXE% install matplotlib -q 2>nul
    
    echo.
    echo [信息] 依赖安装完成
    echo.
)

:: 启动应用
echo ========================================================
echo              🚀 正在启动应用程序
echo ========================================================
echo.
echo [提示] 浏览器将自动打开应用界面
echo [提示] 如果没有自动打开，请手动访问显示的本地地址
echo [提示] 按 Ctrl+C 可以停止服务
echo.

cd /d "%SCRIPT_DIR%"
%PYTHON_EXE% -m streamlit run app.py --server.port=8501

if %errorlevel% neq 0 (
    echo.
    echo ========================================================
    echo                    ❌ 启动失败
    echo ========================================================
    echo.
    echo [错误] 应用启动失败
    echo.
    echo [建议]
    echo 1. 尝试运行 "启动工具.bat" 进行详细诊断
    echo 2. 检查是否有其他程序占用了8501端口
    echo 3. 联系技术支持
    echo.
    pause
)
