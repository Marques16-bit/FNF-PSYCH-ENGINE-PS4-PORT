#!/usr/bin/env bash
# Baixa o OpenOrbis PS4 Toolchain COMPLETO (precisa de link.x, lib/crt1.o e headers libc++).
# Tenta os assets das ultimas releases; o git clone so entra como ultimo recurso.
set -euo pipefail

DEST="${OO_PS4_TOOLCHAIN:-$PWD/.toolchain}"
REPO="OpenOrbis/OpenOrbis-PS4-Toolchain"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

valid() {  # $1 = diretorio candidato
  [ -f "$1/link.x" ] && [ -f "$1/lib/crt1.o" ] && \
  [ -n "$(find "$1/include" -name cstdio -print -quit 2>/dev/null)" ]
}

if valid "$DEST"; then echo "[toolchain] ja presente e completo em $DEST"; exit 0; fi

auth=()
[ -n "${GITHUB_TOKEN:-}" ] && auth=(-H "Authorization: Bearer ${GITHUB_TOKEN}")

try_dir() {  # procura um diretorio valido dentro de $1
  local d
  while IFS= read -r l; do
    d="$(dirname "$l")"
    if valid "$d"; then echo "$d"; return 0; fi
  done < <(find "$1" -name link.x 2>/dev/null)
  return 1
}

SRC=""
echo "[toolchain] consultando releases de $REPO"
json="$(curl -fsSL "${auth[@]}" "https://api.github.com/repos/$REPO/releases?per_page=6" || echo '[]')"
echo "[toolchain] releases/assets disponiveis:"
echo "$json" | jq -r '.[] | "  " + .tag_name + ": " + ([.assets[].name] | join(", "))' || true

# assets ordenados: nomes com "linux" primeiro; ignora windows/macos
mapfile -t URLS < <(echo "$json" | jq -r '
  [ .[] | .assets[]? | select(.name|test("\\.(tar\\.gz|tgz|tar\\.xz|zip)$";"i")) ]
  | map(select(.name|test("win|mac|osx";"i")|not))
  | sort_by(.name|test("linux";"i")|not)
  | .[].browser_download_url' 2>/dev/null || true)

n=0
for url in "${URLS[@]:-}"; do
  [ -z "$url" ] && continue
  n=$((n+1)); [ "$n" -gt 6 ] && break
  echo "[toolchain] tentando $url"
  f="$TMP/asset_$n"; rm -rf "$TMP/x$n"; mkdir -p "$TMP/x$n"
  curl -fsSL -o "$f" "$url" || continue
  case "$url" in
    *.zip) unzip -q "$f" -d "$TMP/x$n" || continue ;;
    *)     tar -xf "$f" -C "$TMP/x$n" || continue ;;
  esac
  rm -f "$f"
  if SRC="$(try_dir "$TMP/x$n")"; then echo "[toolchain] toolchain completo em: $SRC"; break; fi
  echo "[toolchain] asset incompleto (sem headers/libs), proximo..."
  SRC=""
done

if [ -z "$SRC" ]; then
  echo "[toolchain] nenhum asset serviu; tentando git clone (ultimo recurso)"
  git clone --depth 1 "https://github.com/$REPO.git" "$TMP/clone"
  if SRC="$(try_dir "$TMP/clone")"; then :; else SRC=""; fi
fi

if [ -z "$SRC" ]; then
  echo "ERRO: nao achei toolchain completo. Diagnostico do clone:" >&2
  ls "$TMP/clone" >&2 || true
  find "$TMP" -maxdepth 4 \( -name 'cstdio' -o -name 'crt1.o' -o -name 'link.x' \) >&2 || true
  exit 1
fi

rm -rf "$DEST"; mkdir -p "$DEST"
cp -a "$SRC"/. "$DEST"/
find "$DEST/bin" -type f -exec chmod +x {} + 2>/dev/null || true
echo "[toolchain] instalado em $DEST"
ls "$DEST"
