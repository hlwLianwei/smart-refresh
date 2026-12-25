@echo off
rem 同步发布文档：根目录 -> 模块目录（smart-refresh\）
rem 用法：修改根目录 README.md / CHANGELOG.md / LICENSE 后，运行本脚本，再构建 HAR
cd /d "%~dp0.."
for %%F in (README.md CHANGELOG.md LICENSE) do (
  if not exist "%%F" (
    echo ERROR: %%F not found in repo root
    exit /b 1
  )
  copy /y "%%F" "smart-refresh\%%F" >nul
  echo synced: %%F -^> smart-refresh\%%F
)
echo done. Next: hvigorw assembleHar, then ohpm publish
