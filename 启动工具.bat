@echo off
chcp 65001 >nul
title Excel学生成绩可视化工具 - 启动器
setlocal enabledelayedexpansion

echo ========================================================
echo           Excel学生成绩可视化工具
echo ========================================================
echo.
echo [信息] 正在检查系统环境...
echo.

:: 检查Python是否已安装
set PYTHON_FOUND=0
set PYTHON_CMD=python

:: 尝试多种Python命令
where python >nul 2>&1
if %errorlevel% equ 0 (
    set PYTHON_FOUND=1
    set PYTHON_CMD=python
    goto :python_found
)

where python3 >nul 2>&1
if %errorlevel% equ 0 (
    set PYTHON_FOUND=1
    set PYTHON_CMD=python3
    goto :python_found
)

where py >nul 2>&1
if %errorlevel% equ 0 (
    set PYTHON_FOUND=1
    set PYTHON_CMD=py
    goto :python_found
)

:: 检查常见的Python安装路径
set "COMMON_PATHS[0]=%LOCALAPPDATA%\Programs\Python\Python312\python.exe"
set "COMMON_PATHS[1]=%LOCALAPPDATA%\Programs\Python\Python311\python.exe"
set "COMMON_PATHS[2]=%LOCALAPPDATA%\Programs\Python\Python310\python.exe"
set "COMMON_PATHS[3]=%PROGRAMFILES%\Python312\python.exe"
set "COMMON_PATHS[4]=%PROGRAMFILES%\Python311\python.exe"
set "COMMON_PATHS[5]=%PROGRAMFILES%\Python310\python.exe"
set "COMMON_PATHS[6]=%PROGRAMFILES(X86)%\Python312\python.exe"
set "COMMON_PATHS[7]=%PROGRAMFILES(X86)%\Python311\python.exe"
set "COMMON_PATHS[8]=%PROGRAMFILES(X86)%\Python310\python.exe"

for /L %%i in (0,1,8) do (
    if exist "!COMMON_PATHS[%%i]!" (
        set PYTHON_FOUND=1
        set "PYTHON_CMD=!COMMON_PATHS[%%i]!"
        goto :python_found
    )
)

:python_not_found
echo.
echo ========================================================
echo                    ❌ 未检测到Python
echo ========================================================
echo.
echo [错误] 您的电脑上没有安装Python或者Python没有正确配置。
echo.
echo --------------------------------------------------------
echo                    📦 解决方案
echo --------------------------------------------------------
echo.
echo 方案1: 自动下载并安装Python（推荐）
echo     - 我将帮您打开Python官网下载页面
echo     - 下载后双击安装，记得勾选 "Add Python to PATH"
echo.
echo 方案2: 使用便携版Python（无需安装）
echo     - 请运行 "下载便携版Python.bat" 脚本
echo     - 或者联系技术支持获取打包好的完整版本
echo.
echo --------------------------------------------------------
echo.
set /p choice="请选择操作 [1=打开Python下载页, 2=查看便携版说明, 0=退出]: "

if "%choice%"=="1" (
    echo [信息] 正在打开Python官网下载页面...
    start https://www.python.org/downloads/release/python-3120/
    echo.
    echo [提示] 下载完成后，请运行安装程序，并务必勾选 "Add Python to PATH" 选项！
    echo [提示] 安装完成后，请重新运行此脚本。
    echo.
    pause
    exit
) else if "%choice%"=="2" (
    echo.
    echo --------------------------------------------------------
    echo              📱 便携版Python说明
    echo --------------------------------------------------------
    echo.
    echo 便携版Python不需要安装，解压后即可使用。
    echo.
    echo 操作步骤：
    echo 1. 运行 "下载便携版Python.bat" 脚本
    echo 2. 等待下载完成并自动解压
    echo 3. 重新运行此 "启动工具.bat"
    echo.
    echo 或者：
    echo 1. 手动下载 Python 3.12 嵌入式版本
    echo 2. 解压到当前目录的 "python_portable" 文件夹
    echo 3. 重新运行此脚本
    echo.
    pause
    exit
) else (
    echo.
    echo [信息] 程序已退出。
    pause
    exit
)

:python_found
echo.
echo ========================================================
echo                    ✅ Python已检测到
echo ========================================================
echo.
echo [信息] Python路径: %PYTHON_CMD%
echo.

:: 检查Python版本
echo [信息] 正在检查Python版本...
"%PYTHON_CMD%" --version >nul 2>&1
if %errorlevel% equ 0 (
    for /f "tokens=2" %%i in ('"%PYTHON_CMD%" --version 2^>^&1') do set PYTHON_VERSION=%%i
    echo [信息] Python版本: %PYTHON_VERSION%
) else (
    echo [警告] 无法获取Python版本信息
)
echo.

:: 检查pip
echo [信息] 正在检查pip...
"%PYTHON_CMD%" -m pip --version >nul 2>&1
if %errorlevel% neq 0 (
    echo [错误] pip不可用，正在尝试安装pip...
    "%PYTHON_CMD%" -m ensurepip --upgrade >nul 2>&1
    if %errorlevel% neq 0 (
        echo.
        echo ========================================================
        echo                    ❌ pip安装失败
        echo ========================================================
        echo.
        echo [错误] 无法安装pip，请尝试重新安装Python。
        echo [提示] 安装时请确保选择 "Install pip" 选项。
        echo.
        pause
        exit
    )
)
echo [信息] pip已就绪
echo.

:: 检查并安装依赖
echo ========================================================
echo              📦 正在检查并安装依赖包
echo ========================================================
echo.
echo [信息] 这可能需要几分钟时间，请耐心等待...
echo.

:: 创建虚拟环境（可选，为了隔离环境）
if not exist "venv" (
    echo [信息] 创建虚拟环境...
    "%PYTHON_CMD%" -m venv venv
    if %errorlevel% neq 0 (
        echo [警告] 虚拟环境创建失败，将使用全局环境
        set USE_VENV=0
    ) else (
        set USE_VENV=1
        echo [信息] 虚拟环境创建成功
    )
) else (
    set USE_VENV=1
)

:: 确定使用的Python和pip
if "%USE_VENV%"=="1" (
    set "VENV_PYTHON=%~dp0venv\Scripts\python.exe"
    set "VENV_PIP=%~dp0venv\Scripts\pip.exe"
) else (
    set "VENV_PYTHON=%PYTHON_CMD%"
    set "VENV_PIP=%PYTHON_CMD% -m pip"
)

:: 升级pip
echo.
echo [信息] 升级pip...
"%VENV_PYTHON%" -m pip install --upgrade pip >nul 2>&1

:: 安装依赖
echo.
echo [信息] 安装项目依赖...
echo.

:: 逐个安装依赖，以便更好地处理错误
set DEPENDENCIES=streamlit pandas openpyxl plotly matplotlib

for %%pkg in (%DEPENDENCIES%) do (
    echo [信息] 正在安装 %%pkg ...
    "%VENV_PIP%" install %%pkg -q
    if %errorlevel% equ 0 (
        echo [成功] %%pkg 安装完成
    ) else (
        echo [警告] %%pkg 安装可能遇到问题，尝试继续...
    )
)

:: 检查依赖是否安装成功
echo.
echo [信息] 验证依赖安装...
set ALL_OK=1

for %%pkg in (%DEPENDENCIES%) do (
    "%VENV_PYTHON%" -c "import %%pkg" >nul 2>&1
    if %errorlevel% equ 0 (
        echo [成功] %%pkg 验证通过
    ) else (
        echo [错误] %%pkg 验证失败
        set ALL_OK=0
    )
)

if "%ALL_OK%"=="0" (
    echo.
    echo ========================================================
    echo              ⚠️ 部分依赖安装失败
    echo ========================================================
    echo.
    echo [提示] 请尝试以下方法：
    echo 1. 检查网络连接
    echo 2. 尝试使用国内镜像源
    echo 3. 联系技术支持
    echo.
    set /p continue="是否继续尝试启动？[Y/N]: "
    if /I not "%continue%"=="Y" (
        pause
        exit
    )
)

echo.
echo ========================================================
echo              ✅ 环境配置完成！
echo ========================================================
echo.
echo [信息] 正在启动Excel学生成绩可视化工具...
echo [信息] 请稍候，浏览器将自动打开...
echo.
echo [提示] 如果浏览器没有自动打开，请手动访问显示的本地地址
echo.

:: 启动应用
cd /d "%~dp0"
"%VENV_PYTHON%" -m streamlit run app.py --server.headless=false

if %errorlevel% neq 0 (
    echo.
    echo ========================================================
    echo                    ❌ 启动失败
    echo ========================================================
    echo.
    echo [错误] 应用启动失败，请检查错误信息。
    echo.
    pause
)

endlocal
