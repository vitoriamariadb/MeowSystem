#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
PATCH="$RAIZ/dados/patches/cosmic-comp-movimento-suave.patch"
falhas=0
ok()    { printf '  ok    %s\n' "$*"; }
falha() { printf '  FALHA %s\n' "$*"; falhas=$((falhas+1)); }
mais() { grep -E '^\+' "$PATCH" | grep -v '^+++'; }

echo "== o patch do movimento está na série, obrigatório, com marcador próprio"
grep -qE '^req[[:space:]]+cosmic-comp-movimento-suave\.patch[[:space:]]+AURORA-MOVIMENTO-SUAVE$' "$RAIZ/dados/patches/series" \
  && ok "linha req na série" || falha "o patch não está na série como req"
[ "$(grep -cE '^(req|opt)[[:space:]]' "$RAIZ/dados/patches/series")" = "$(grep -cE '^req[[:space:]]' "$RAIZ/dados/patches/series")" ] \
  && ok "a série segue toda obrigatória" || falha "há patch opcional na série"
mais | grep -qF '"AURORA-MOVIMENTO-SUAVE-1"' && mais | grep -q '^+#\[used\]' \
  && ok "o marcador sobrevive ao linker" || falha "falta o marcador com #[used]"

echo "== a curva: pousa devagar em vez de largar devagar"
n="$(mais | grep -c 'EaseOutQuart as EaseInOutCubic')"
[ "$n" = 6 ] && ok "os seis arquivos do shell trocam a curva no import" || falha "a curva devia trocar em 6 imports, troca em $n"
grep -q '^diff --git a/src/backend/' "$PATCH" && falha "o patch toca o backend de render" || ok "o backend de render fica como veio"

echo "== a duração: 400 ms, e o minimizar fica como veio"
n="$(mais | grep -c 'Duration::from_millis(400)')"
[ "$n" = 3 ] && ok "as três constantes de 350 ms passam a 400 ms" || falha "esperava 3 constantes em 400 ms, vieram $n"
grep -E '^[+-]' "$PATCH" | grep -q 'MINIMIZE_ANIMATION_DURATION: Duration' && falha "o patch mexe na duração do minimizar" || ok "a duração do minimizar não muda"

echo "== a janela que surge: só a janela nova, pelo caminho do desminimizar"
mais | grep -q 'pub fn surgir(&mut self, mapped: &CosmicMapped)' && ok "FloatingLayout::surgir existe" || falha "falta o surgir"
[ "$(mais | grep -c 'floating_layer.surgir(&mapped);')" = 1 ] && ok "chamado num lugar só, o de janela nova" || falha "o surgir devia ser chamado uma vez"
mais | grep -q 'Animation::Unminimize' && ok "reusa a animação do desminimizar, que já escala e esmaece" || falha "o surgir não reusa o desminimizar"
grep -E '^[+-]' "$PATCH" | grep -v '^+++\|^---' | grep -q 'fn map_anchored\|fn map_internal' \
  && falha "o patch mexe no map_internal: soltar janela arrastada passaria a animar" || ok "map_internal fica como veio"
mais | grep -qiE 'zenity|chrome|firefox|steam' && falha "o patch cita um app" || ok "o código não cita app nenhum"

[ "$falhas" = 0 ] && { echo "ok: o movimento do compositor está na série"; exit 0; }
echo "movimento-do-compositor: $falhas falha(s)"; exit 1
