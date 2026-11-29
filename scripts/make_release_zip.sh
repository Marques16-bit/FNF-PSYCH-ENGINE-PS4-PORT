#!/usr/bin/env bash
# Empacota a base (sem build/ e sem baixados) em um ZIP para extrair na raiz do repo.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="${1:-psych-ps4-base.zip}"
rm -f "$OUT"
zip -r "$OUT" . -x 'build/*' 'build-full/*' '.toolchain/*' 'third_party/*' '.git/*' '*.zip'
echo "gerado: $OUT"
