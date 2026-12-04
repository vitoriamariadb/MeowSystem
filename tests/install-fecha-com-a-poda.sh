#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
falhas=0
ok()    { printf '  ok    %s\n' "$*"; }
falha() { printf '  FALHA %s\n' "$*"; falhas=$((falhas+1)); }
igual() { if [ "$2" = "$3" ]; then ok "$1"; else falha "$1 (esperado '$3', veio '$2')"; fi; }

command -v python3 >/dev/null 2>&1 || { printf 'pulado: sem python3\n'; exit 3; }

H="$T/casa"; E="$H/.local/state/meowsystem"; alvo="$E/extensoes/.target"
mkdir -p "$E/extensoes/a" "$alvo/release/deps" "$H/.cache/meowsystem"
REG="$T/registro.tsv"
sed 's#^\(extensoes-alvo\t[^\t]*\t[^\t]*\t[^\t]*\t[^\t]*\t\)8192#\11#' "$RAIZ/dados/contratos/espaco.tsv" > "$REG"
printf 'x' > "$E/extensoes/a/carimbo"
for h in 1 2 3 4; do
  head -c 500000 /dev/zero > "$alvo/release/deps/libx-000000000000000$h.rlib"
  touch -d "$((5 - h)) hours ago" "$alvo/release/deps/libx-000000000000000$h.rlib"
done
printf '#!/bin/sh\n' > "$alvo/release/meowsystem-a"; chmod 755 "$alvo/release/meowsystem-a"
unidades() { ls "$alvo/release/deps" | wc -l; }

instalar() {
  env -i PATH="$PATH" HOME="$H" USER=t NO_COLOR=1 MEOW_IGNORA_DESKTOP=1 MEOW_PONTE=/nao/existe \
    ESPACO_REGISTRO="$REG" ESPACO_DISCO_USO_PCT=10 bash "$RAIZ/install.sh" "$@" 2>&1
}

echo "== a etapa da poda é a última antes da atualização"
grep -q 'etapa_autoreparo etapa_espaco etapa_atualiza)' "$RAIZ/install.sh" \
  && ok "espaco vem depois do autoreparo e antes da atualização" || falha "a etapa espaco saiu do fim do install.sh"

echo "== ensaio: diz o que cortaria e não corta"
saida="$(instalar --dry-run --etapa espaco)"
igual "o ensaio deixa as quatro unidades" "$(unidades)" 4
grep -q '1 etapa(s) mudariam nesta passagem' <<< "$saida" && ok "e diz que a etapa mudaria" || falha "o ensaio não disse que mudaria: $(tail -3 <<< "$saida")"

echo "== de verdade: corta o que passa do teto e a segunda passada não corta nada"
saida="$(instalar --etapa espaco)"
[ "$(unidades)" -lt 4 ] && ok "cortou unidade velha do alvo dos applets (sobraram $(unidades))" || falha "nada foi cortado: $(tail -5 <<< "$saida")"
grep -q 'liberou' <<< "$saida" && ok "e diz quanto liberou" || falha "não disse quanto liberou: $(tail -5 <<< "$saida")"
[ -x "$alvo/release/meowsystem-a" ] && ok "o binário em uso fica" || falha "o binário em uso sumiu"
antes="$(unidades)"
saida="$(instalar --etapa espaco)"
igual "a segunda passada não corta" "$(unidades)" "$antes"
grep -q 'Pronto. 1 passagem, 1 etapas, nada mais a escrever' <<< "$saida" && ok "e fecha sem nada a escrever" || falha "a segunda passada ainda tinha o que escrever: $(tail -4 <<< "$saida")"

[ "$falhas" = 0 ] && { echo "ok: o install fecha com a poda do disco"; exit 0; }
echo "install-fecha-com-a-poda: $falhas falha(s)"; exit 1
