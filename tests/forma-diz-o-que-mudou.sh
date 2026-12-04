#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
H="$(mktemp -d)"; trap 'rm -rf "$H"' EXIT
falhas=0
ok()    { printf '  ok    %s\n' "$*"; }
falha() { printf '  FALHA %s\n' "$*"; falhas=$((falhas+1)); }

P="$H/.config/cosmic/com.system76.CosmicPanel.Panel/v1"
D="$H/.config/cosmic/com.system76.CosmicPanel.Dock/v1"
mkdir -p "$P" "$D" "$H/.config/meow" "$H/.local/state/meowsystem"
printf '3' > "$P/margin"; printf '8' > "$D/margin"
printf 'Some((None, None))' > "$D/size_wings"

rodar() {
  env -i PATH="$PATH" HOME="$H" USER=t NO_COLOR=1 LOG_NIVEL=info MEOW_IGNORA_DESKTOP=1 MEOW_PONTE=/nao/existe \
    FORMA_MARGEM_PAINEL=8 FORMA_MARGEM_DOCK=8 FORMA_ALA_INICIAL_DOCK=L FORMA_ALA_FINAL_DOCK=S \
    bash "$RAIZ/scripts/forma.sh" 2>&1
}

saida="$(rodar)"
grep -q 'Panel: margin estava em 3 e voltou para 8' <<< "$saida" \
  && ok "diz a chave, o valor de antes e o de depois" || falha "não disse o que desfez na margem: $saida"
grep -q 'Dock: size_wings estava em Some((None, None)) e voltou para Some((Some(L), Some(S)))' <<< "$saida" \
  && ok "diz o mesmo das alas da dock" || falha "não disse o que desfez nas alas: $saida"
grep -q 'Dock: margin ' <<< "$saida" && falha "falou de chave que não mudou" || ok "não fala de chave que já conferia"
[ "$(cat "$P/margin")" = 8 ] && ok "a margem ficou no valor pedido" || falha "a margem não foi gravada"

saida="$(rodar)"
grep -q 'estava em\|passou a' <<< "$saida" && falha "a segunda passada disse que mudou: $saida" || ok "a segunda passada não escreve nem diz que mudou"
grep -q 'forma já conforme' <<< "$saida" && ok "e diz que já confere" || falha "a segunda passada não disse que confere: $saida"

[ "$falhas" = 0 ] && { echo "ok: a forma diz o que mudou"; exit 0; }
echo "FALHOU: $falhas achado(s)"; exit 1
