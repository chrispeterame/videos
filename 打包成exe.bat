@echo off
chcp 65001 >nul
title 打包Excel可视化工具为exe
setlocal enabledelayedexpansion

echo ========================================================
echo           📦 打包Excel学生成绩可视化工具
echo ========================================================
echo.
echo [信息] 此脚本将把应用程序打包成独立的exe文件
echo [信息] 打包后的exe文件可以在没有Python环境的电脑上运行
echo.
echo [警告] 打包过程需要较长时间，请耐心等待
echo [警告] 打包后的文件会比较大（约300-500MB）
echo.

:: 检查Python环境
echo [信息] 检查Python环境...
set PYTHON_EXE=python

where python >nul 2>&1
if %errorlevel% neq 0 (
    if exist "%~dp0python_portable\python.exe" (
        set "PYTHON_EXE=%~dp0python_portable\python.exe"
    ) else (
        echo.
        echo ========================================================
        echo                    ❌ 未检测到Python
        echo ========================================================
        echo.
        echo [错误] 需要Python环境才能进行打包
        echo [提示] 请先运行 "下载便携版Python.bat" 或安装Python
        echo.
        pause
        exit
    )
)

echo [信息] Python路径: %PYTHON_EXE%
echo.

:: 检查并安装PyInstaller
echo [信息] 检查PyInstaller...
%PYTHON_EXE% -c "import PyInstaller" >nul 2>&1
if %errorlevel% neq 0 (
    echo [信息] 正在安装PyInstaller...
    %PYTHON_EXE% -m pip install pyinstaller -q
    if %errorlevel% neq 0 (
        echo.
        echo [错误] PyInstaller安装失败
        echo [提示] 请检查网络连接或手动安装: pip install pyinstaller
        echo.
        pause
        exit
    )
    echo [成功] PyInstaller安装完成
) else (
    echo [信息] PyInstaller已就绪
)
echo.

:: 检查依赖
echo [信息] 检查项目依赖...

set DEPS_OK=1
for %%pkg in (streamlit pandas openpyxl plotly matplotlib) do (
    %PYTHON_EXE% -c "import %%pkg" >nul 2>&1
    if %errorlevel% neq 0 (
        echo [缺失] %%pkg
        set DEPS_OK=0
    ) else (
        echo [就绪] %%pkg
    )
)

if %DEPS_OK% equ 0 (
    echo.
    echo [信息] 正在安装缺失的依赖...
    %PYTHON_EXE% -m pip install streamlit pandas openpyxl plotly matplotlib -q
    echo [信息] 依赖安装完成
)
echo.

:: 创建打包规格文件
echo [信息] 准备打包配置...

set "BUILD_DIR=%~dp0build"
set "DIST_DIR=%~dp0dist"

:: 清理旧的构建文件
if exist "%BUILD_DIR%" (
    rmdir /s /q "%BUILD_DIR%"
)
if exist "%DIST_DIR%" (
    rmdir /s /q "%DIST_DIR%"
)

:: 创建临时启动脚本
echo [信息] 创建启动脚本...

(
echo import sys
echo import os
echo.
echo # 添加当前目录到Python路径
echo if getattr(sys, 'frozen', False):
echo     # 打包后的环境
echo     application_path = sys._MEIPASS
echo else:
echo     # 开发环境
echo     application_path = os.path.dirname(os.path.abspath(__file__))
echo.
echo sys.path.insert(0, application_path)
echo.
echo # 导入并运行Streamlit应用
echo from streamlit.web import cli as stcli
echo.
echo if __name__ == '__main__':
echo     # 设置Streamlit参数
echo     sys.argv = [
echo         'streamlit', 
echo         'run', 
echo         os.path.join(application_path, 'app.py'),
echo         '--server.headless=false',
echo         '--server.port=8501',
echo         '--browser.gatherUsageStats=false'
echo     ]
echo     sys.exit(stcli.main())
) > "%~dp0run_app.py"

echo [成功] 启动脚本创建完成
echo.

:: 开始打包
echo ========================================================
echo              🚀 开始打包应用程序
echo ========================================================
echo.
echo [信息] 这可能需要5-15分钟，请耐心等待...
echo [信息] 打包过程中请不要关闭此窗口
echo.

:: 使用PyInstaller打包
cd /d "%~dp0"

%PYTHON_EXE% -m PyInstaller ^
    --name="Excel学生成绩可视化工具" ^
    --onefile ^
    --windowed ^
    --add-data="app.py;." ^
    --add-data="data_processor.py;." ^
    --hidden-import=streamlit ^
    --hidden-import=pandas ^
    --hidden-import=openpyxl ^
    --hidden-import=plotly ^
    --hidden-import=matplotlib ^
    --hidden-import=numpy ^
    --hidden-import=PIL ^
    --hidden-import=altair ^
    --hidden-import=click ^
    --hidden-import=git ^
    --hidden-import=importlib_metadata ^
    --hidden-import=packaging ^
    --hidden-import=protobuf ^
    --hidden-import=pyarrow ^
    --hidden-import=pympler ^
    --hidden-import=requests ^
    --hidden-import=rich ^
    --hidden-import=tenacity ^
    --hidden-import=tornado ^
    --hidden-import=typing_extensions ^
    --hidden-import=tzlocal ^
    --hidden-import=validators ^
    --hidden-import=watchdog ^
    --hidden-import=blinker ^
    --hidden-import=cachetools ^
    --hidden-import=certifi ^
    --hidden-import=charset_normalizer ^
    --hidden-import=click ^
    --hidden-import=colorama ^
    --hidden-import=contourpy ^
    --hidden-import=cycler ^
    --hidden-import=et_xmlfile ^
    --hidden-import=fonttools ^
    --hidden-import=fsspec ^
    --hidden-import=idna ^
    --hidden-import=jinja2 ^
    --hidden-import=kiwisolver ^
    --hidden-import=markdown_it ^
    --hidden-import=markupsafe ^
    --hidden-import=mdurl ^
    --hidden-import=pygments ^
    --hidden-import=pyparsing ^
    --hidden-import=python_dateutil ^
    --hidden-import=pytz ^
    --hidden-import=requests ^
    --hidden-import=six ^
    --hidden-import=tenacity ^
    --hidden-import=toml ^
    --hidden-import=toolz ^
    --hidden-import=tornado ^
    --hidden-import=urllib3 ^
    --hidden-import=wcwidth ^
    --hidden-import=xlsxwriter ^
    --icon=NONE ^
    run_app.py

if %errorlevel% neq 0 (
    echo.
    echo ========================================================
    echo                    ❌ 打包失败
    echo ========================================================
    echo.
    echo [错误] PyInstaller打包失败
    echo.
    echo [可能的原因]
    echo 1. 缺少某些依赖包
    echo 2. Python版本兼容性问题
    echo 3. 系统权限不足
    echo.
    echo [解决方案]
    echo 1. 尝试运行: pip install --upgrade streamlit pandas openpyxl plotly matplotlib
    echo 2. 检查Python版本（建议使用Python 3.10-3.12）
    echo 3. 以管理员身份运行此脚本
    echo.
    pause
    exit
)

echo.
echo ========================================================
echo              ✅ 打包完成！
echo ========================================================
echo.
echo [成功] 可执行文件已生成
echo.
echo [文件位置]
echo %DIST_DIR%\Excel学生成绩可视化工具.exe
echo.
echo [文件大小] 约 300-500 MB
echo.
echo [使用方法]
echo 1. 将 "Excel学生成绩可视化工具.exe" 复制到任何电脑
echo 2. 双击运行即可，无需安装Python
echo 3. 首次运行可能需要10-30秒加载时间
echo.
echo [注意事项]
echo 1. 首次运行会在同目录生成一些临时文件
echo 2. 建议将exe文件放在独立的文件夹中
echo 3. 如果遇到问题，可以尝试以管理员身份运行
echo.

:: 清理临时文件
echo [信息] 清理临时文件...
if exist "%BUILD_DIR%" (
    rmdir /s /q "%BUILD_DIR%"
)
if exist "%~dp0run_app.py" (
    del "%~dp0run_app.py"
)
if exist "%~dp0Excel学生成绩可视化工具.spec" (
    del "%~dp0Excel学生成绩可视化工具.spec"
)
echo [信息] 临时文件已清理
echo.

set /p open_dir="是否打开输出目录？[Y/N]: "
if /I "%open_dir%"=="Y" (
    explorer "%DIST_DIR%"
)

echo.
echo [信息] 打包程序已完成！
echo.
pause
endlocal
