@echo off
chcp 936 >nul 2>nul
setlocal
cd /d "%~dp0"
title TeleAgent 云电脑保活

rem ---- 1. 盘符根目录检查（会导致 EPERM mkdir）----
set "HERE=%~dp0"
if "%HERE:~3%"=="" (
  echo [错误] 当前目录是盘符根目录： %HERE%
  echo npm 在盘根运行会报 EPERM: mkdir 失败。
  echo 请把项目移到子目录，例如 D:\teleai-keepalive\ ，再运行本脚本。
  pause
  exit /b 1
)

rem ---- 2. 定位 package.json（兼容解压后多一层文件夹）----
if exist "package.json" goto pkgs_found
for /d %%d in (*) do (
  if exist "%%d\package.json" (
    echo 在子目录 %%d 里找到项目，自动切换进去。
    cd /d "%%d"
    goto pkgs_found
  )
)
echo [错误] 当前目录和一级子目录里都没有 package.json。
echo 当前目录内容：
dir /b
echo.
echo 用下面这条命令找出 package.json 的真实位置，然后把本脚本复制到那一层：
echo     dir /s /b package.json
pause
exit /b 1

:pkgs_found
echo 工作目录： %CD%

rem ---- 3. 完整性检查：server.mjs 必须和 package.json 同级 ----
if exist "keepalive\web\server.mjs" goto files_ok
echo.
echo [错误] 找不到 keepalive\web\server.mjs
echo 说明项目文件不完整：package.json 在 %CD% ，但 keepalive 文件夹没跟过来。
echo.
echo 当前目录内容：
dir /b
echo.
echo 全盘找一下 server.mjs 到底在哪：
dir /s /b server.mjs 2^>nul
echo.
echo 解决办法：把 GitHub 压缩包里的 keepalive 文件夹整体复制到 %CD% 下，
echo 或者干脆重新解压一份完整的项目，不要手动拆开搬。
pause
exit /b 1

:files_ok
rem ---- 4. Node 检查 ----
where node >nul 2>nul
if errorlevel 1 (
  echo [错误] 没有找到 node 命令。
  echo 请先安装 Node.js 20 或更高版本： https://nodejs.org/zh-cn
  echo 安装完成后重新打开命令行窗口再试。
  pause
  exit /b 1
)
for /f "delims=" %%v in ('node -v') do set NODEV=%%v
echo 已检测到 Node.js %NODEV%

rem ---- 5. 安装依赖 ----
if exist "node_modules\ws" goto deps_ok
echo 正在安装依赖 ...
call npm install
if errorlevel 1 (
  echo.
  echo [错误] 依赖安装失败。常见原因：
  echo   1. 项目放在盘符根目录（如 D:\ ），需移到子目录
  echo   2. 杀毒软件 / Windows 受控文件夹访问拦截
  echo   3. 权限不足，右键以管理员身份运行
  pause
  exit /b 1
)
echo 依赖就绪。若出现 vulnerabilities 提示属正常告警，不要执行 npm audit fix --force。

:deps_ok
rem ---- 6. 口令 ----
if exist "keepalive\web\data\auth.json" goto run

set "PW=%~1"
if "%PW%"=="" set /p PW=请设置管理员口令（至少 8 位，建议纯字母数字）:
set "PW=%PW:"=%"
set "PW=%PW:'=%"
if "%PW:~7%"=="" (
  echo [错误] 口令至少 8 位，当前只输入了 "%PW%" ，请重新运行本脚本。
  pause
  exit /b 1
)

echo.
echo 控制台地址： http://127.0.0.1:8787
echo 浏览器几秒后自动打开，关闭本窗口即停止保活。
start "" /min cmd /c "timeout /t 4 >nul & start http://127.0.0.1:8787"
node "keepalive\web\server.mjs" --port 8787 --password "%PW%"
goto end

:run
echo.
echo 检测到已设置过口令，直接启动。
echo （如需重设口令，删掉 keepalive\web\data\auth.json 后再运行本脚本）
echo 控制台地址： http://127.0.0.1:8787
start "" /min cmd /c "timeout /t 4 >nul & start http://127.0.0.1:8787"
node "keepalive\web\server.mjs" --port 8787

:end
echo.
echo 服务已退出。
pause
