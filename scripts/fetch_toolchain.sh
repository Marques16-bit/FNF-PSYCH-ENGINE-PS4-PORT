#!/usr/bin/env bash
# Baixa o OpenOrbis PS4 Toolchain (release oficial; fallback: git clone).
set -euo pipefail

DEST="${OO_PS4_TOOLCHAIN:-$PWD/.toolchain}"
REPO="OpenOrbis/OpenOrbis-PS4-Toolchain"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if [ -f "$DEST/link.x" ]; then
  echo "[toolchain] ja presente em $DEST"
  exit 0
fi

auth=()
[ -n "${GITHUB_TOKEN:-}" ] && auth=(-H "Authorization: Bearer ${GITHUB_TOKEN}")

echo "[toolchain] consultando ultima release de $REPO"
json="$(curl -fsSL "${auth[@]}" "https://api.github.com/repos/$REPO/releases/latest" || true)"
url=""
if [ -n "$json" ]; then
  echo "[toolchain] assets encontrados:"
  echo "$json" | jq -r '.assets[]?.name' | sed 's/^/   - /' || true
  url="$(echo "$json" | jq -r '[.assets[]? | select(.name|test("linux";"i")) | select(.name|test("\\.(tar\\.gz|tgz|tar\\.xz|zip)$";"i"))][0].browser_download_url // empty')"
fi

SRC=""
if [ -n "$url" ]; then
  echo "[toolchain] baixando $url"
  f="$TMP/$(basename "$url")"
  curl -fsSL -o "$f" "$url"
  mkdir -p "$TMP/x"
  case "$f" in
    *.zip) unzip -q "$f" -d "$TMP/x" ;;
    *)     tar -xf "$f" -C "$TMP/x" ;;
  esac
  link="$(find "$TMP/x" -name link.x -print -quit || true)"
  [ -n "$link" ] && SRC="$(dirname "$link")"
fi

if [ -z "$SRC" ]; then
  echo "[toolchain] release sem toolchain utilizavel; usando git clone"
  git clone --depth 1 "https://github.com/$REPO.git" "$TMP/clone"
  link="$(find "$TMP/clone" -name link.x -print -quit || true)"
  [ -n "$link" ] && SRC="$(dirname "$link")"
fi

if [ -z "$SRC" ]; then
  echo "ERRO: link.x nao encontrado. Estrutura obtida:" >&2
  find "$TMP" -maxdepth 3 | head -60 >&2
  exit 1
fi

mkdir -p "$DEST"
cp -a "$SRC"/. "$DEST"/
find "$DEST/bin" -type f \( -path '*linux*' -o -name 'PkgTool*' \) -exec chmod +x {} + 2>/dev/null || true
echo "[toolchain] instalado em $DEST"
ls "$DEST" "$DEST/bin" 2>/dev/null || true
