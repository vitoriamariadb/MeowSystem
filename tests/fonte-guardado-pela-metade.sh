#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
falhas=0
ok()    { printf '  ok    %s\n' "$*"; }
falha() { printf '  FALHA %s\n' "$*"; falhas=$((falhas+1)); }
igual() { if [ "$2" = "$3" ]; then ok "$1"; else falha "$1 (esperado '$3', veio '$2')"; fi; }

eval "$(sed -n '/^_cp_arquivos_do_dsc() {/,/^_cp_baixar_fonte() {/p' "$RAIZ/scripts/compositor_patches.sh" | sed '$d')"

dsc="$T/cosmic-comp_1.0.dsc"
printf 'Format: 3.0 (native)\nFiles:\n abc 10 cosmic-comp_1.0.tar.xz\nOutro: x\n' > "$dsc"
printf '0123456789' > "$T/cosmic-comp_1.0.tar.xz"
_cp_guardado_inteiro "$dsc"; igual "o fonte do tamanho declarado é inteiro" "$?" "0"
printf '01234' > "$T/cosmic-comp_1.0.tar.xz"
_cp_guardado_inteiro "$dsc"; igual "o fonte menor que o declarado está pela metade" "$?" "1"
rm -f "$T/cosmic-comp_1.0.tar.xz"
_cp_guardado_inteiro "$dsc"; igual "o fonte que falta está pela metade" "$?" "1"
printf '01234' > "$T/cosmic-comp_1.0.tar.xz"; : > "$T/vizinho.tar.xz"
_cp_descartar_guardado "$dsc"
igual "o descarte tira o .dsc e o arquivo dele" "$(ls "$T" | tr '\n' ' ')" "vizinho.tar.xz "
grep -q '_cp_guardado_inteiro "\$dsc"' "$RAIZ/scripts/compositor_patches.sh" && ok "a baixa confere o guardado antes de extrair" || falha "a baixa não confere o guardado"

[ "$falhas" = "0" ] || { printf '%s falha(s)\n' "$falhas"; exit 1; }
printf 'tudo certo\n'
