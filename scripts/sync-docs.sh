#!/bin/bash
# 同步发布文档：根目录 → 模块目录（smart-refresh/）
# 用法：修改根目录 README.md / CHANGELOG.md / LICENSE 后，运行本脚本，再构建 HAR
# 场景：ohpm publish 要求 HAR 内包含 README/LICENSE/CHANGELOG，
#       而 hvigor 只打包模块目录，因此发布前必须同步。
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="$ROOT/smart-refresh"
for f in README.md CHANGELOG.md LICENSE; do
  if [ ! -f "$ROOT/$f" ]; then
    echo "ERROR: $ROOT/$f 不存在，请检查仓库根目录"; exit 1
  fi
  cp "$ROOT/$f" "$TARGET/$f"
  echo "synced: $f -> smart-refresh/$f"
done
echo "done. 接下来执行: hvigorw assembleHar -> ohpm publish"
