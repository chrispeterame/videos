@echo off
title Excel学生成绩可视化工具

echo ==========================================
echo    Excel学生成绩可视化工具
echo ==========================================
echo.

set SCRIPT_DIR=%~dp0

set PORTABLE_PYTHON=%SCRIPT_DIR%python_portable\python.exe
set PORTABLE_PIP=%SCRIPT_DIR%python_portable\Scripts\pip.exe
set VENV_PYTHON=%SCRIPT_DIR%venv\Scripts\python.exe
set VENV_PIP=%SCRIPT_DIR%venv\Scripts\pip.exe

set PYTHON_TO_USE=
set PIP_TO_USE=

if exist "%PORTABLE_PYTHON%" (
    echo [OK] 找到便携版Python
    echo [路径] %PORTABLE_PYTHON%
    set PYTHON_TO_USE=%PORTABLE_PYTHON%
    
    if exist "%VENV_PYTHON%" (
        echo [OK] 找到虚拟环境
        set PYTHON_TO_USE=%VENV_PYTHON%
        set PIP_TO_USE=%VENV_PIP%
    ) else (
        set PIP_TO_USE=%PORTABLE_PIP%
    )
) else (
    echo [--] 未找到便携版Python
    
    where python >nul 2>&1
    if %errorlevel% equ 0 (
        echo [OK] 找到系统Python
        set PYTHON_TO_USE=python
        set PIP_TO_USE=python -m pip
    ) else (
        echo.
        echo ==========================================
        echo    错误：未找到Python环境
        echo ==========================================
        echo.
        echo 请运行 "下载便携版Python.bat" 或安装Python
        echo.
        pause
        exit
    )
)

echo.
echo [信息] 使用的Python: %PYTHON_TO_USE%

"%PYTHON_TO_USE%" --version >nul 2>&1
if %errorlevel% equ 0 (
    for /f "tokens=2" %%i in ('"%PYTHON_TO_USE%" --version 2^>^&1') do (
        echo [版本] %%i
    )
)

echo.
echo ==========================================
echo    检查依赖包
echo ==========================================
echo.

set NEED_INSTALL=0

"%PYTHON_TO_USE%" -c "import streamlit" >nul 2>&1
if %errorlevel% neq 0 (
    echo [--] 缺少: streamlit
    set NEED_INSTALL=1
) else (
    echo [OK] 已安装: streamlit
)

"%PYTHON_TO_USE%" -c "import pandas" >nul 2>&1
if %errorlevel% neq 0 (
    echo [--] 缺少: pandas
    set NEED_INSTALL=1
) else (
    echo [OK] 已安装: pandas
)

"%PYTHON_TO_USE%" -c "import openpyxl" >nul 2>&1
if %errorlevel% neq 0 (
    echo [--] 缺少: openpyxl
    set NEED_INSTALL=1
) else (
    echo [OK] 已安装: openpyxl
)

"%PYTHON_TO_USE%" -c "import plotly" >nul 2>&1
if %errorlevel% neq 0 (
    echo [--] 缺少: plotly
    set NEED_INSTALL=1
) else (
    echo [OK] 已安装: plotly
)

if %NEED_INSTALL% equ 1 (
    echo.
    echo ==========================================
    echo    正在安装依赖包
    echo ==========================================
    echo.
    echo 这可能需要几分钟，请耐心等待...
    echo.
    
    "%PYTHON_TO_USE%" -m pip install --upgrade pip -i https://pypi.tuna.tsinghua.edu.cn/simple
    
    echo.
    echo [安装] streamlit...
    "%PYTHON_TO_USE%" -m pip install streamlit -i https://pypi.tuna.tsinghua.edu.cn/simple
    
    echo.
    echo [安装] pandas...
    "%PYTHON_TO_USE%" -m pip install pandas -i https://pypi.tuna.tsinghua.edu.cn/simple
    
    echo.
    echo [安装] openpyxl...
    "%PYTHON_TO_USE%" -m pip install openpyxl -i https://pypi.tuna.tsinghua.edu.cn/simple
    
    echo.
    echo [安装] plotly...
    "%PYTHON_TO_USE%" -m pip install plotly -i https://pypi.tuna.tsinghua.edu.cn/simple
    
    echo.
    echo [安装] matplotlib...
    "%PYTHON_TO_USE%" -m pip install matplotlib -i https://pypi.tuna.tsinghua.edu.cn/simple
    
    echo.
    echo ==========================================
    echo    依赖安装完成
    echo ==========================================
) else (
    echo.
    echo [OK] 所有依赖已就绪
)

echo.
echo ==========================================
echo    正在启动应用程序
echo ==========================================
echo.
echo [提示] 浏览器将自动打开
echo [提示] 如果没有打开，请手动访问显示的地址
echo [提示] 按 Ctrl+C 可以停止服务
echo.

cd /d "%SCRIPT_DIR%"
"%PYTHON_TO_USE%" -m streamlit run app.py --server.port=8501

if %errorlevel% neq 0 (
    echo.
    echo ==========================================
    echo    启动失败
    echo ==========================================
    echo.
    echo 请检查错误信息，或联系技术支持
    echo.
    pause
)
