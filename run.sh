#!/bin/sh
set -eu
cd "$(dirname "$0")"
if [ -n "${CREEKSIDE_GODOT:-}" ]; then
    engine="$CREEKSIDE_GODOT"
elif command -v godot >/dev/null 2>&1; then
    engine=godot
elif command -v godot4 >/dev/null 2>&1; then
    engine=godot4
elif [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
    engine=/Applications/Godot.app/Contents/MacOS/Godot
else
    echo "请安装 Godot 4，或将 CREEKSIDE_GODOT 设为 Godot 可执行文件的完整路径。" >&2
    exit 1
fi
"$engine" --headless --editor --path . --import
exec "$engine" --path . "$@"
