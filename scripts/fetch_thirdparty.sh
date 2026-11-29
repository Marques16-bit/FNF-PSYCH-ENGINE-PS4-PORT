#!/usr/bin/env bash
# Baixa Lua 5.4 (C puro, sem JIT) e stb (image + vorbis) para third_party/.
set -euo pipefail
cd "$(dirname "$0")/.."

LUA_VER="5.4.7"
LUA_URL="https://www.lua.org/ftp/lua-${LUA_VER}.tar.gz"
STB_RAW="https://raw.githubusercontent.com/nothings/stb/master"

mkdir -p third_party/stb

if [ ! -f third_party/lua/src/lua.h ]; then
  echo "[3rd] Lua ${LUA_VER}"
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  curl -fsSL -o "$tmp/lua.tgz" "$LUA_URL"
  echo "[3rd] sha256 lua: $(sha256sum "$tmp/lua.tgz" | cut -d' ' -f1)"
  if [ -n "${LUA_SHA256:-}" ]; then
    echo "${LUA_SHA256}  $tmp/lua.tgz" | sha256sum -c -
  fi
  mkdir -p third_party/lua
  tar -xzf "$tmp/lua.tgz" -C third_party/lua --strip-components=1
fi

for f in stb_image.h stb_vorbis.c; do
  if [ ! -s "third_party/stb/$f" ]; then
    echo "[3rd] $f"
    curl -fsSL -o "third_party/stb/$f" "$STB_RAW/$f"
  fi
done
echo "[3rd] ok"
