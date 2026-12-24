#!/usr/bin/env bash
set -uo pipefail

MEOW_RAIZ="${MEOW_RAIZ:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
# shellcheck source=lib/comum.sh
. "$MEOW_RAIZ/scripts/lib/comum.sh"

PAPEL_CURA=1797539427
PAPEL_TETO_BLOCOS=16
PAPEL_TETO_MB=512
PAPEL_REINICIOS_DO_SUPERVISOR=10

PAPEL_PROC="${MEOW_PAPEL_PROC:-/proc}"
PAPEL_ESPERA="${MEOW_PAPEL_ESPERA:-15}"
PAPEL_MARCA="$MEOW_ESTADO/papel-memoria.dia"

ACAO="${1:-aplicar}"
case "$ACAO" in
  aplicar|conferir) ;;
  --conferir) ACAO="conferir" ;;
  -h|--help)
    printf 'uso: %s [aplicar|conferir]\n\n' "$(basename "$0")"
    printf '  aplicar   acima do teto, encerra o cosmic-bg da sessão e espera o cosmic-session abrir outro\n'
    printf '            (nunca com jogo aberto, no máximo uma vez por dia)\n'
    printf '  conferir  não encerra nem escreve nada (0 igual ou só aviso · 1 acima do teto · 3 sem cosmic-bg)\n\n'
    printf 'teto: %s blocos memfd ou %s MB, somando RAM e troca\n' "$PAPEL_TETO_BLOCOS" "$PAPEL_TETO_MB"
    exit 0 ;;
  *) meow_erro "uso: papel_memoria.sh [aplicar|conferir]"; exit "$MEOW_ERRO" ;;
esac
# shellcheck disable=SC2034
[ "$ACAO" = "conferir" ] && MEOW_SECO=1

_papel_versao() {
  local estado="" versao=""
  read -r estado versao < <(dpkg-query -W -f='${db:Status-Status} ${Version}\n' cosmic-bg 2>/dev/null)
  [ "$estado" = installed ] && printf '%s' "$versao"
}

_papel_versao_velha() {
  [[ "$1" =~ ~([0-9]{10})~ ]] && [ "${BASH_REMATCH[1]}" -lt "$PAPEL_CURA" ]
}

_papel_e_da_sessao() {
  local p="$PAPEL_PROC/$1" dono="" pai="" exe casa
  read -r dono pai < <(awk '$1 == "PPid:" { p = $2 } $1 == "Uid:" { u = $2 } END { print u, p }' "$p/status" 2>/dev/null)
  [ "$dono" = "$(id -u)" ] || return 1
  [ "$(cat "$PAPEL_PROC/${pai:-0}/comm" 2>/dev/null)" = cosmic-session ] || return 1
  exe="$(readlink "$p/exe" 2>/dev/null)"
  [ "${exe% (deleted)}" = "$PAPEL_EXE" ] || return 1
  casa="$(tr '\0' '\n' 2>/dev/null < "$p/environ" | sed -n 's/^HOME=//p' | head -n1)"
  [ -n "$casa" ] && [ "${casa%/}" = "${HOME%/}" ]
}

_papel_pid() {
  local p
  for p in $(pgrep -u "$(id -u)" -x cosmic-bg 2>/dev/null); do
    _papel_e_da_sessao "$p" && { printf '%s' "$p"; return 0; }
  done
  return 1
}

_papel_medir() {
  local p="$PAPEL_PROC/$1" fds=() do_processo
  mapfile -t fds < <(find "$p/fd" -maxdepth 1 -lname '*/memfd:*' 2>/dev/null)
  BLOCOS=0; BYTES_DOS_BLOCOS=0
  if [ "${#fds[@]}" -gt 0 ]; then
    read -r BLOCOS BYTES_DOS_BLOCOS < <(stat -L -c '%d:%i %b %B' "${fds[@]}" 2>/dev/null | sort -u |
      awk '{ n++; s += $2 * $3 } END { printf "%d %.0f\n", n, s }')
  fi
  do_processo="$(awk '$1 == "RssAnon:" || $1 == "RssFile:" || $1 == "VmSwap:" { s += $2; n++ }
    END { if (n) printf "%.0f", s * 1024 }' "$p/status" 2>/dev/null)"
  [ -n "$do_processo" ] || return 1
  MEGAS=$(( (do_processo + BYTES_DOS_BLOCOS) / 1048576 ))
}

_papel_acima() { [ "$BLOCOS" -gt "$PAPEL_TETO_BLOCOS" ] || [ "$MEGAS" -gt "$PAPEL_TETO_MB" ]; }

_papel_impedimento() {
  local n
  if meow_jogo_aberto; then printf 'há jogo aberto'; return 0; fi
  if [ "$(cat "$PAPEL_MARCA" 2>/dev/null)" = "$(date +%F)" ]; then printf 'já reiniciou hoje'; return 0; fi
  n="$(journalctl --user -b -t cosmic-session --no-pager 2>/dev/null |
    grep -oE 'restarting process cosmic-bg \(restart [0-9]+' | tail -n1 | grep -oE '[0-9]+$')"
  if [ "${n:-0}" -ge "$PAPEL_REINICIOS_DO_SUPERVISOR" ]; then
    printf 'o cosmic-session demoraria a abrir outro, e a espera dele zera no próximo login'; return 0
  fi
  return 1
}

_papel_reiniciar() {
  local velho="$1" versao="$2" novo="" fim conta
  conta="versão ${versao:-desconhecida}, $BLOCOS blocos, $BYTES_DOS_BLOCOS bytes nos blocos, $MEGAS MB de RAM e troca"
  case "$(readlink "$PAPEL_PROC/$velho/exe" 2>/dev/null)" in
    *' (deleted)') conta="$conta, aberto antes da última atualização" ;;
  esac
  if ! { mkdir -p "$MEOW_ESTADO" && date +%F > "$PAPEL_MARCA"; }; then
    meow_erro "papel de parede: não consegui marcar o dia do reinício, e sem a marca ele não reinicia"
    return "$MEOW_ERRO"
  fi
  if ! _papel_e_da_sessao "$velho" || ! env kill -TERM "$velho" 2>/dev/null; then
    meow_registrar "papel_memoria.sh não encerrou o cosmic-bg ($conta)"
    meow_erro "papel de parede: o cosmic-bg não aceitou o encerramento"
    return "$MEOW_ERRO"
  fi
  fim=$((SECONDS + PAPEL_ESPERA))
  while :; do
    novo="$(_papel_pid)" && [ "$novo" != "$velho" ] && break
    novo=""
    [ "$SECONDS" -lt "$fim" ] || break
    sleep 0.3
  done
  if [ -z "$novo" ]; then
    meow_registrar "papel_memoria.sh encerrou o cosmic-bg e o cosmic-session não abriu outro em $PAPEL_ESPERA s ($conta)"
    meow_erro "papel de parede: o cosmic-session não abriu outro cosmic-bg em $PAPEL_ESPERA s"
    return "$MEOW_ERRO"
  fi
  meow_registrar "papel_memoria.sh reiniciou o cosmic-bg ($conta)"
  meow_muda "papel de parede: o cosmic-bg soltou $MEGAS MB, e o cosmic-session abriu outro"
  return "$MEOW_DIVERGENTE"
}

PAPEL_EXE="$(command -v cosmic-bg 2>/dev/null)" && PAPEL_EXE="$(readlink -f "$PAPEL_EXE")"
if [ -z "$PAPEL_EXE" ]; then
  meow_pula "papel de parede: o cosmic-bg não está instalado"
  exit "$MEOW_SEM_DEPENDENCIA"
fi
VERSAO="$(_papel_versao)"

velha=0
_papel_versao_velha "$VERSAO" && velha=1
_papel_avisar_a_versao() {
  [ "$velha" = 0 ] || meow_aviso "papel de parede: o cosmic-bg $VERSAO é de antes da cura e pode segurar memória a cada troca de imagem; a atualização do sistema traz a versão curada"
}

if ! PID="$(_papel_pid)" || ! _papel_medir "$PID"; then
  _papel_avisar_a_versao
  [ "$velha" = 1 ] || meow_ok "papel de parede: nenhum cosmic-bg desta sessão no ar"
  exit "$MEOW_OK"
fi

medido="papel de parede: $BLOCOS blocos e $MEGAS MB de RAM e troca (teto de $PAPEL_TETO_BLOCOS blocos e $PAPEL_TETO_MB MB)"
if ! _papel_acima; then
  _papel_avisar_a_versao
  meow_ok "$medido"
  exit "$MEOW_OK"
fi

if impedimento="$(_papel_impedimento)"; then
  meow_aviso "$medido; não reinicia agora: $impedimento"
  _papel_avisar_a_versao
  exit "$MEOW_OK"
fi

meow_muda "$medido"
_papel_avisar_a_versao
meow_seco && exit "$MEOW_DIVERGENTE"
_papel_reiniciar "$PID" "$VERSAO"
exit $?
