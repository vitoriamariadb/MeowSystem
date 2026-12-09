#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
S="$RAIZ/packs/meowsystem/icones/sistema"
falhas=0
ok()    { printf '  ok    %s\n' "$*"; }
falha() { printf '  FALHA %s\n' "$*"; falhas=$((falhas+1)); }
acesos() { grep -o '<path d="M[0-9. ]*A[0-9]* [0-9]* 0 0 1 [0-9. ]*"/>' "$S/$1.svg" | wc -l; }
dedos()  { grep -o '<ellipse[^>]*fill="currentColor"' "$S/$1.svg" | wc -l; }

echo "== o Wi-Fi do pack dos gatos: a cabeça e três arcos que acendem com o sinal"
n=3
for e in excellent good ok weak; do
  [ "$(acesos "network-wireless-signal-$e")" = "$n" ] \
    && ok "sinal $e acende $n arco(s)" || falha "sinal $e devia acender $n arco(s), acende $(acesos "network-wireless-signal-$e")"
  n=$((n-1))
done
distintos="$(for f in "$S"/network-wireless-*.svg; do sha256sum < "$f"; done | sort -u | wc -l)"
[ "$distintos" = "$(ls "$S"/network-wireless-*.svg | wc -l)" ] \
  && ok "cada estado tem o seu desenho" || falha "há estado de Wi-Fi com desenho repetido"
sem_gato="$(grep -L 'M18.4 31.6L22.2 34.5' "$S"/network-wireless-*.svg "$S/wifi.svg" | tr '\n' ' ')"
[ -z "$sem_gato" ] && ok "todo estado traz a cabeça do gato" || falha "estado sem a cabeça do gato: $sem_gato"
grep -q 'stroke-dasharray' "$S/network-wireless-signal-excellent.svg" \
  && falha "o sinal cheio voltou aos bigodes pontilhados, que não se leem a 22 px" || ok "o sinal não usa pontilhado"

echo "== o Desempenho: a pata, com os dedos acesos pelo modo"
for par in economia:1 equilibrado:2 desempenho:4; do
  m="${par%%:*}"; q="${par##*:}"
  [ "$(dedos "performance-$m")" = "$q" ] \
    && ok "$m acende $q dedo(s)" || falha "$m devia acender $q dedo(s), acende $(dedos "performance-$m")"
done
[ "$(dedos performance)" = 4 ] && ok "o ícone do applet é a pata cheia" || falha "o ícone do applet não é a pata"
velho="$(grep -l 'a17 17 0 1 1 34 0' "$S"/performance*.svg | tr '\n' ' ')"
[ -z "$velho" ] && ok "o velocímetro saiu" || falha "ainda há velocímetro em: $velho"
recusados=""
for f in "$S"/network-wireless-*.svg "$S"/performance*.svg "$S/wifi.svg"; do
  python3 -I "$RAIZ/scripts/glifo_tracado.py" "$f" >/dev/null 2>&1 || recusados="$recusados $(basename "$f")"
done
[ -z "$recusados" ] && ok "os desenhos são só traçado" || falha "a checagem de traçado recusa:$recusados"

echo "== os applets no painel: gato no meowsystem, e o Dracula com o desenho dele"
D="$RAIZ/packs/dracula/icones/sistema"
recusados=""; iguais=""; faltam=""
for n in $(cd "$RAIZ/dados/extensoes" && ls *.pino | sed 's/\.pino$//'); do
  python3 -I "$RAIZ/scripts/glifo_tracado.py" "$S/$n.svg" >/dev/null 2>&1 || recusados="$recusados $n"
  [ -s "$D/$n.svg" ] || { faltam="$faltam $n"; continue; }
  cmp -s "$S/$n.svg" "$D/$n.svg" && iguais="$iguais $n"
done
[ -z "$recusados" ] && ok "os desenhos de applet do meowsystem são só traçado" || falha "a checagem de traçado recusa:$recusados"
[ -z "$faltam" ] && ok "o Dracula tem o desenho dele de cada applet" || falha "o Dracula herdaria o gato em:$faltam"
[ -z "$iguais" ] && ok "e nenhum é o do gato" || falha "o Dracula ficou com o desenho do gato em:$iguais"

echo "== o menu do Desempenho no Dracula: a vela, com a chama que cresce pelo modo"
chama() { grep -o '<path fill="currentColor" d="M24 [0-9.]*' "$D/performance-$1-symbolic.svg" | grep -o '[0-9.]*$'; }
e="$(chama economia)"; q="$(chama equilibrado)"; d="$(chama desempenho)"
[ -n "$e" ] && [ -n "$q" ] && [ -n "$d" ] && awk -v e="$e" -v q="$q" -v d="$d" 'BEGIN{exit !(e>q && q>d)}' \
  && ok "a ponta da chama sobe da economia ao desempenho" || falha "a chama não cresce pelo modo (topo: $e $q $d)"
recusados=""
for f in "$D"/performance*.svg; do
  python3 -I "$RAIZ/scripts/glifo_tracado.py" "$f" >/dev/null 2>&1 || recusados="$recusados $(basename "$f")"
done
[ -z "$recusados" ] && ok "os desenhos do Desempenho no Dracula são só traçado" || falha "a checagem de traçado recusa:$recusados"

[ "$falhas" = 0 ] && { echo "ok: o gato está no Wi-Fi e no Desempenho"; exit 0; }
echo "FALHOU: $falhas achado(s)"; exit 1
