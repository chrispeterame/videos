@echo off
chcp 65001 >nul
title 下载便携版Python
setlocal enabledelayedexpansion

echo ========================================================
echo           下载便携版Python（无需安装）
echo ========================================================
echo.
echo [信息] 正在准备下载便携版Python...
echo.

:: 设置下载路径和版本
set PYTHON_VERSION=3.12.0
set PYTHON_EMBED_URL=https://www.python.org/ftp/python/%PYTHON_VERSION%/python-%PYTHON_VERSION%-embed-amd64.zip
set GET_PIP_URL=https://bootstrap.pypa.io/get-pip.py
set DOWNLOAD_DIR=%~dp0downloads
set PORTABLE_DIR=%~dp0python_portable

:: 创建下载目录
if not exist "%DOWNLOAD_DIR%" (
    mkdir "%DOWNLOAD_DIR%"
)

echo [信息] Python版本: %PYTHON_VERSION%
echo [信息] 下载目录: %DOWNLOAD_DIR%
echo [信息] 安装目录: %PORTABLE_DIR%
echo.

:: 检查是否已有便携版Python
if exist "%PORTABLE_DIR%\python.exe" (
    echo.
    echo ========================================================
    echo              ✅ 便携版Python已存在
    echo ========================================================
    echo.
    echo [信息] 检测到 %PORTABLE_DIR%\python.exe
    echo [信息] 您可以直接运行 "启动工具.bat"
    echo.
    set /p reinstall="是否重新下载？[Y/N]: "
    if /I not "%reinstall%"=="Y" (
        echo.
        echo [信息] 正在退出...
        timeout /t 2 >nul
        exit
    )
)

echo.
echo ========================================================
echo              📥 开始下载便携版Python
echo ========================================================
echo.
echo [警告] 这将下载约 30MB 的文件，需要一定时间
echo [警告] 请确保网络连接正常
echo.
set /p confirm="是否继续？[Y/N]: "
if /I not "%confirm%"=="Y" (
    echo.
    echo [信息] 下载已取消。
    pause
    exit
)

echo.
echo [信息] 正在下载 Python 嵌入式版本...
echo [信息] URL: %PYTHON_EMBED_URL%
echo.

:: 使用PowerShell下载
powershell -Command "& { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri '%PYTHON_EMBED_URL%' -OutFile '%DOWNLOAD_DIR%\python_embed.zip' -UseBasicParsing }"

if %errorlevel% neq 0 (
    echo.
    echo ========================================================
    echo                    ❌ 下载失败
    echo ========================================================
    echo.
    echo [错误] 无法下载Python嵌入式版本
    echo.
    echo [解决方案]
    echo 1. 请检查网络连接
    echo 2. 或者手动下载：
    echo    访问: %PYTHON_EMBED_URL%
    echo    下载后解压到: %PORTABLE_DIR%
    echo.
    pause
    exit
)

echo [成功] Python嵌入式版本下载完成
echo.

:: 解压文件
echo [信息] 正在解压文件...
echo.

if exist "%PORTABLE_DIR%" (
    rmdir /s /q "%PORTABLE_DIR%"
)

mkdir "%PORTABLE_DIR%"

:: 使用PowerShell解压
powershell -Command "& { Expand-Archive -Path '%DOWNLOAD_DIR%\python_embed.zip' -DestinationPath '%PORTABLE_DIR%' -Force }"

if %errorlevel% neq 0 (
    echo.
    echo ========================================================
    echo                    ❌ 解压失败
    echo ========================================================
    echo.
    echo [错误] 无法解压文件
    echo [提示] 请手动解压 %DOWNLOAD_DIR%\python_embed.zip 到 %PORTABLE_DIR%
    echo.
    pause
    exit
)

echo [成功] 文件解压完成
echo.

:: 下载get-pip.py
echo [信息] 正在下载pip安装脚本...
echo [信息] URL: %GET_PIP_URL%
echo.

powershell -Command "& { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri '%GET_PIP_URL%' -OutFile '%PORTABLE_DIR%\get-pip.py' -UseBasicParsing }"

if %errorlevel% neq 0 (
    echo.
    echo ========================================================
    echo                    ⚠️ pip下载失败
    echo ========================================================
    echo.
    echo [警告] 无法下载pip，部分功能可能受限
    echo [提示] 您可以尝试手动安装依赖
    echo.
    pause
) else (
    echo [成功] pip安装脚本下载完成
    echo.
    
    :: 修改Python配置文件以允许安装包
    echo [信息] 配置Python环境...
    
    set "PYTHON_PTH=%PORTABLE_DIR%\python%PYTHON_VERSION:.=%.pth"
    
    :: 检查并修改.pth文件
    if exist "%PYTHON_PTH%" (
        :: 取消注释 import site
        powershell -Command "& { (Get-Content '%PYTHON_PTH%') -replace '^#import site$', 'import site' | Set-Content '%PYTHON_PTH%' }"
        echo [成功] Python配置已更新
    ) else (
        echo [警告] 未找到配置文件: %PYTHON_PTH%
    )
    echo.
    
    :: 安装pip
    echo [信息] 正在安装pip...
    cd /d "%PORTABLE_DIR%"
    python.exe get-pip.py --no-warn-script-location
    
    if %errorlevel% neq 0 (
        echo.
        echo [警告] pip安装可能遇到问题
        echo [提示] 您可以尝试手动运行: python.exe get-pip.py
        echo.
    ) else (
        echo [成功] pip安装完成
    )
)

echo.
echo ========================================================
echo              ✅ 便携版Python下载完成！
echo ========================================================
echo.
echo [信息] 便携版Python已安装到: %PORTABLE_DIR%
echo.
echo [下一步操作]
echo 1. 运行 "启动工具.bat" 启动应用
echo 2. 脚本会自动检测并使用便携版Python
echo.
echo [提示] 如果遇到问题，请检查以下内容：
echo - 确保 %PORTABLE_DIR%\python.exe 存在
echo - 确保网络连接正常（首次运行需要下载依赖）
echo.
set /p start_now="是否立即启动工具？[Y/N]: "
if /I "%start_now%"=="Y" (
    echo.
    echo [信息] 正在启动...
    cd /d "%~dp0"
    call "启动工具.bat"
) else (
    echo.
    echo [信息] 您可以稍后运行 "启动工具.bat" 来启动工具。
    echo.
    pause
)

endlocal
