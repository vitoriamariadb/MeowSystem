#!/usr/bin/env bash
set -uo pipefail

MEOW_RAIZ="${MEOW_RAIZ:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
# shellcheck source=lib/comum.sh
. "$MEOW_RAIZ/scripts/lib/comum.sh"

ENERGIA_ESTADO="${MEOW_ENERGIA_ESTADO:-$MEOW_RAIZ/scripts/energia.sh}"
ENERGIA_TRAVA="${ENERGIA_TRAVA:-80}"
ENERGIA_GPU_BOOST="${ENERGIA_GPU_BOOST:-sim}"
ENERGIA_WIFI="${ENERGIA_WIFI:-sim}"
ENERGIA_CABO="${ENERGIA_CABO:-sim}"

ACAO="${1:-aplicar}"
case "$ACAO" in
  aplicar|conferir) ;;
  --conferir) ACAO="conferir" ;;
  -h|--help)
    printf 'uso: %s [aplicar|conferir]\n\n' "$(basename "$0")"
    printf '  aplicar   o que o estado da energia diz solto volta ao lugar, pela ponte root\n'
    printf '  conferir  não escreve nada (0 igual · 1 divergente · 3 falta a ponte root)\n\n'
    printf 'conf: ENERGIA_TRAVA (50 a 100 | nao) · ENERGIA_GPU_BOOST · ENERGIA_WIFI · ENERGIA_CABO (sim | nao)\n'
    exit 0 ;;
  *) meow_erro "uso: energia_etapa.sh [aplicar|conferir]"; exit "$MEOW_ERRO" ;;
esac
# shellcheck disable=SC2034
[ "$ACAO" = "conferir" ] && MEOW_SECO=1

_energia_soltos() {
  local estado linha
  estado="$(MEOW_ENERGIA_CONF="$MEOW_CONF_ARQUIVO" bash "$ENERGIA_ESTADO" estado 2>/dev/null)"
  while IFS= read -r linha; do
    case "$linha" in
      bateria=furada) [ "$ENERGIA_TRAVA" = nao ] || echo "a trava da bateria furou: carrega acima do limite com a trava ligada" ;;
      bateria=livre) case "$ENERGIA_TRAVA" in nao|100) ;; *) echo "a trava de carga da bateria está solta" ;; esac ;;
      wifi=on) [ "$ENERGIA_WIFI" = nao ] || echo "a economia de energia do Wi-Fi está ligada" ;;
      cabo_eee=on) [ "$ENERGIA_CABO" = nao ] || echo "o EEE do cabo de rede está ligado" ;;
      gpu_boost=off) [ "$ENERGIA_GPU_BOOST" = nao ] || echo "o nvidia-powerd está parado" ;;
    esac
  done <<< "$estado"
}

_energia_pedir_a_ponte() {
  if ! meow_ponte_viva; then
    meow_pula "energia: a ponte root não está de pé, o «Instalar tudo» a levanta"
    return "$MEOW_SEM_DEPENDENCIA"
  fi
  if ! grep -qx 'energia-aplicar)' "$MEOW_PONTE" 2>/dev/null; then
    meow_pula "energia: a ponte root instalada é de antes deste conserto, o «Instalar tudo» a renova"
    return "$MEOW_SEM_DEPENDENCIA"
  fi
  local saida rc
  saida="$(sudo -n "$MEOW_PONTE" energia-aplicar </dev/null 2>&1)"; rc=$?
  [ -z "$saida" ] || printf '%s\n' "$saida" | sed 's/^/  ~~   /'
  if [ "$rc" != 0 ]; then
    meow_erro "a ponte root não aplicou a energia (rc $rc): o «Instalar tudo» a atualiza"
    return "$MEOW_ERRO"
  fi
  return "$MEOW_OK"
}

soltos="$(_energia_soltos)"
if [ -z "$soltos" ]; then
  meow_ok "energia: bateria, Wi-Fi, cabo e placa de vídeo como a conf pede"
  exit "$MEOW_OK"
fi
while IFS= read -r linha; do meow_muda "energia: $linha"; done <<< "$soltos"
meow_seco && exit "$MEOW_DIVERGENTE"
_energia_pedir_a_ponte || exit $?
meow_registrar "energia_etapa.sh aplicado"
exit "$MEOW_DIVERGENTE"
