@echo off
title 下载并配置便携版Python

echo ==========================================
echo    下载并配置便携版Python
echo ==========================================
echo.

set SCRIPT_DIR=%~dp0
set PYTHON_MAJOR=312
set PYTHON_VERSION=3.12.0
set DOWNLOAD_DIR=%SCRIPT_DIR%downloads
set PORTABLE_DIR=%SCRIPT_DIR%python_portable

if not exist "%DOWNLOAD_DIR%" (
    mkdir "%DOWNLOAD_DIR%"
)

echo [信息] Python版本: %PYTHON_VERSION%
echo [信息] 安装目录: %PORTABLE_DIR%
echo.

if exist "%PORTABLE_DIR%\python.exe" (
    echo.
    echo ==========================================
    echo    便携版Python已存在
    echo ==========================================
    echo.
    echo [路径] %PORTABLE_DIR%\python.exe
    echo.
    set /p reinstall="是否重新下载配置？[Y/N]: "
    if /I not "%reinstall%"=="Y" (
        echo.
        echo [信息] 正在退出...
        timeout /t 2 >nul
        exit
    )
)

echo.
echo ==========================================
echo    开始下载
echo ==========================================
echo.
echo [警告] 将下载约 30MB 文件
echo [警告] 请确保网络连接正常
echo.
set /p confirm="是否继续？[Y/N]: "
if /I not "%confirm%"=="Y" (
    echo [信息] 已取消
    pause
    exit
)

echo.
echo [下载] Python嵌入式版本...
set PYTHON_URL=https://www.python.org/ftp/python/%PYTHON_VERSION%/python-%PYTHON_VERSION%-embed-amd64.zip

powershell -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri '%PYTHON_URL%' -OutFile '%DOWNLOAD_DIR%\python_embed.zip' -UseBasicParsing"

if %errorlevel% neq 0 (
    echo.
    echo [错误] 下载失败！
    echo.
    echo 手动下载方法：
    echo 1. 访问: %PYTHON_URL%
    echo 2. 下载后解压到: %PORTABLE_DIR%
    echo.
    pause
    exit
)

echo [OK] 下载完成

echo.
echo [解压] 正在解压...

if exist "%PORTABLE_DIR%" (
    rmdir /s /q "%PORTABLE_DIR%"
)

mkdir "%PORTABLE_DIR%"

powershell -Command "Expand-Archive -Path '%DOWNLOAD_DIR%\python_embed.zip' -DestinationPath '%PORTABLE_DIR%' -Force"

if %errorlevel% neq 0 (
    echo [错误] 解压失败
    echo [提示] 请手动解压 %DOWNLOAD_DIR%\python_embed.zip 到 %PORTABLE_DIR%
    pause
    exit
)

echo [OK] 解压完成

echo.
echo [配置] 配置Python环境...

set "PTH_FILE=%PORTABLE_DIR%\python%PYTHON_MAJOR%._pth"
set "PTH_FILE2=%PORTABLE_DIR%\python%PYTHON_MAJOR%.pth"

echo [检查] 配置文件...

if exist "%PTH_FILE%" (
    echo [找到] %PTH_FILE%
    
    echo [修改] 启用import site...
    powershell -Command "(Get-Content '%PTH_FILE%') -replace '^#import site', 'import site' | Set-Content '%PTH_FILE%'"
    
    echo [添加] 路径配置...
    echo.>> "%PTH_FILE%"
    echo Lib\site-packages>> "%PTH_FILE%"
    echo .>> "%PTH_FILE%"
    
) else if exist "%PTH_FILE2%" (
    echo [找到] %PTH_FILE2%
    
    echo [修改] 启用import site...
    powershell -Command "(Get-Content '%PTH_FILE2%') -replace '^#import site', 'import site' | Set-Content '%PTH_FILE2%'"
    
) else (
    echo [警告] 未找到标准配置文件
    echo [创建] 自定义配置...
    
    echo import site> "%PTH_FILE2%"
    echo Lib\site-packages>> "%PTH_FILE2%"
    echo .>> "%PTH_FILE2%"
    echo python%PYTHON_MAJOR%.zip>> "%PTH_FILE2%"
)

echo [OK] 配置完成

echo.
echo [下载] get-pip.py...
set PIP_URL=https://bootstrap.pypa.io/get-pip.py

powershell -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri '%PIP_URL%' -OutFile '%PORTABLE_DIR%\get-pip.py' -UseBasicParsing"

if %errorlevel% neq 0 (
    echo.
    echo [警告] pip下载失败
    echo.
    echo 可以尝试手动安装：
    echo 1. 下载 get-pip.py 到 %PORTABLE_DIR%
    echo 2. 运行: %PORTABLE_DIR%\python.exe %PORTABLE_DIR%\get-pip.py
    echo.
    pause
) else (
    echo [OK] 下载完成
    
    echo.
    echo [安装] pip...
    cd /d "%PORTABLE_DIR%"
    python.exe get-pip.py --no-warn-script-location -i https://pypi.tuna.tsinghua.edu.cn/simple
    
    if %errorlevel% neq 0 (
        echo [警告] pip安装可能有问题
    ) else (
        echo [OK] pip安装完成
    )
)

echo.
echo ==========================================
echo    配置完成！
echo ==========================================
echo.
echo [路径] %PORTABLE_DIR%
echo.
echo [验证] 检查Python...
"%PORTABLE_DIR%\python.exe" --version

if %errorlevel% equ 0 (
    echo.
    echo [验证] 检查pip...
    "%PORTABLE_DIR%\python.exe" -m pip --version
    
    if %errorlevel% equ 0 (
        echo.
        echo ==========================================
        echo    ✅ 全部配置成功！
        echo ==========================================
    ) else (
        echo.
        echo ==========================================
        echo    ⚠️ pip可能有问题
        echo ==========================================
    )
)

echo.
echo [下一步] 运行 "启动Excel工具.bat" 启动应用
echo.

set /p start="是否立即启动？[Y/N]: "
if /I "%start%"=="Y" (
    cd /d "%SCRIPT_DIR%"
    call "启动Excel工具.bat"
) else (
    echo.
    echo [信息] 稍后双击 "启动Excel工具.bat" 即可启动
    echo.
    pause
)
