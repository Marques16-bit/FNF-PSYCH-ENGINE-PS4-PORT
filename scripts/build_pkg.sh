#!/usr/bin/env bash
# Gera eboot.bin + param.sfo + .pkg a partir de build/psych.elf
set -euo pipefail
cd "$(dirname "$0")/.."

OO="${OO_PS4_TOOLCHAIN:?defina OO_PS4_TOOLCHAIN}"
BUILD="${BUILD:-build}"
ELF="${ELF:-$BUILD/psych.elf}"
PKGDIR="$BUILD/pkg"
export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1

case "$(uname -s)" in
  Linux)  BIN="$OO/bin/linux" ;;
  Darwin) BIN="$OO/bin/macos" ;;
  *)      BIN="$OO/bin/windows" ;;
esac
[ -d "$BIN" ] || { echo "ERRO: $BIN nao existe. Conteudo de $OO/bin:"; ls "$OO/bin" || true; exit 1; }

find_tool() { for n in "$@"; do [ -x "$BIN/$n" ] && { echo "$BIN/$n"; return 0; }; done; return 1; }

PKGTOOL="$(find_tool PkgTool.Core PkgTool.Core.exe)" || { echo "ERRO: PkgTool.Core ausente em $BIN"; ls "$BIN"; exit 1; }
FSELF="$(find_tool create-fself create-eboot)"      || { echo "ERRO: create-fself/create-eboot ausente em $BIN"; ls "$BIN"; exit 1; }
GP4="$(find_tool create-gp4)"                        || { echo "ERRO: create-gp4 ausente em $BIN"; ls "$BIN"; exit 1; }
echo "[pkg] PkgTool=$PKGTOOL"; echo "[pkg] fself=$FSELF"; echo "[pkg] gp4=$GP4"

[ -f "$ELF" ] || { echo "ERRO: $ELF nao existe (rode make antes)"; exit 1; }

CID="$(python3 scripts/make_sfo.py --get CONTENT_ID)"

rm -rf "$PKGDIR"
mkdir -p "$PKGDIR/sce_sys" "$PKGDIR/sce_module"
ABS_ELF="$(cd "$(dirname "$ELF")" && pwd)/$(basename "$ELF")"

# 1) param.sfo
python3 scripts/make_sfo.py --out "$PKGDIR/sce_sys/param.sfo" --pkgtool "$PKGTOOL"

# 2) icone (obrigatorio)
cp sce_sys/icon0.png "$PKGDIR/sce_sys/icon0.png"
[ -f sce_sys/pic0.png ] && cp sce_sys/pic0.png "$PKGDIR/sce_sys/pic0.png" || true

# 3) eboot.bin (SELF)
(
  cd "$PKGDIR"
  if [[ "$FSELF" == *create-fself ]]; then
    "$FSELF" -in="$ABS_ELF" -out=eboot.oelf --eboot eboot.bin --paid 0x3800000000000011
  else
    "$FSELF" -in="$ABS_ELF" -out=eboot.oelf --eboot eboot.bin
  fi
)
[ -f "$PKGDIR/eboot.bin" ] || { echo "ERRO: eboot.bin nao foi gerado"; exit 1; }

# 4) modulos de sistema usados pela libc do toolchain
FILES="eboot.bin sce_sys/param.sfo sce_sys/icon0.png"
[ -f "$PKGDIR/sce_sys/pic0.png" ] && FILES="$FILES sce_sys/pic0.png"
for m in libc.prx libSceFios2.prx; do
  src="$(find "$OO" -path '*sce_module*' -name "$m" -print -quit 2>/dev/null || true)"
  if [ -n "$src" ]; then cp "$src" "$PKGDIR/sce_module/$m"; FILES="$FILES sce_module/$m";
  else echo "[pkg] aviso: $m nao encontrado no toolchain (seguindo sem ele)"; fi
done
right="$(find "$OO" -name right.sprx -print -quit 2>/dev/null || true)"
if [ -n "$right" ]; then mkdir -p "$PKGDIR/sce_sys/about"; cp "$right" "$PKGDIR/sce_sys/about/right.sprx"; FILES="$FILES sce_sys/about/right.sprx"; fi

# 5) gp4 + pkg
(
  cd "$PKGDIR"
  "$GP4" -out pkg.gp4 --content-id="$CID" --files "$FILES"
  "$PKGTOOL" pkg_build pkg.gp4 .
)

PKG="$(find "$PKGDIR" -maxdepth 1 -name '*.pkg' -print -quit)"
[ -n "$PKG" ] || { echo "ERRO: nenhum .pkg gerado em $PKGDIR"; ls -la "$PKGDIR"; exit 1; }
echo "[pkg] OK -> $PKG ($(du -h "$PKG" | cut -f1))"
