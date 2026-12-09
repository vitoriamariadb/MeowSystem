#!/usr/bin/env bash
set -u
export LC_ALL=C

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ "$EUID" = 0 ]; then
  SYS=/sys
  NM_DROPIN=/etc/NetworkManager/conf.d/99-meowsystem-wifi.conf
  LAR="$(sed -n 's/^lar=//p' "$AQUI/perfil" 2>/dev/null)"
  CONF="${LAR:-/nonexistent}/.config/meow/meow.conf"
  REARME=/run/meowsystem-energia-rearme
else
  SYS="${MEOW_ENERGIA_SYS:-/sys}"
  NM_DROPIN="${MEOW_ENERGIA_NM_DROPIN:-/etc/NetworkManager/conf.d/99-meowsystem-wifi.conf}"
  CONF="${MEOW_ENERGIA_CONF:-${HOME:-/nonexistent}/.config/meow/meow.conf}"
  REARME="${MEOW_ENERGIA_REARME:-/nonexistent/rearme}"
fi
ACER_SAUDE="$SYS/bus/wmi/drivers/acer-wmi-battery/health_mode"
ACER_ALVO=80
POWERD=nvidia-powerd.service
falhou=0

tem() { command -v "$1" >/dev/null 2>&1; }
ler() { cat "$1" 2>/dev/null; }
mudou() { echo "$*"; tem logger && logger -t meowsystem-energia -- "$*" 2>/dev/null; return 0; }
falha() { echo "energia: FALHOU $*" >&2; falhou=1; }

valor_da_chave() {
  [ -f "$CONF" ] || return 0
  sed -n "s/^[[:space:]]*$1=//p" "$CONF" 2>/dev/null | sed -n '${s/#.*//; s/["'"'"'[:space:]]//g; p}'
}

chave_sim_nao() {
  case "$(valor_da_chave "$1")" in nao) echo nao ;; *) echo sim ;; esac
}

alvo_da_trava() {
  local v
  v="$(valor_da_chave ENERGIA_TRAVA)"
  case "$v" in
    nao) echo nao ;;
    ''|*[!0-9]*) echo 80 ;;
    *) if [ "$v" -ge 50 ] && [ "$v" -le 100 ]; then echo "$v"; else echo 80; fi ;;
  esac
}

bateria_dir() {
  local d
  for d in "$SYS"/class/power_supply/*; do
    [ "$(ler "$d/type")" = Battery ] || continue
    [ "$(ler "$d/scope")" = Device ] && continue
    echo "$d"
    return 0
  done
  return 1
}

na_tomada() {
  local d
  for d in "$SYS"/class/power_supply/*; do
    [ "$(ler "$d/type")" = Mains ] && [ "$(ler "$d/online")" = 1 ] && return 0
  done
  return 1
}

mecanismo() {
  if [ -r "$1/charge_control_end_threshold" ]; then echo kernel
  elif [ -r "$ACER_SAUDE" ]; then echo acer
  fi
}

limite_lido() {
  case "$2" in
    kernel) ler "$1/charge_control_end_threshold" ;;
    acer) [ "$(ler "$ACER_SAUDE")" = 1 ] && echo "$ACER_ALVO" || echo 100 ;;
  esac
}

pode_o_alvo() {
  [ "$1" != kernel ] || return 0
  [ "$2" = nao ] || [ "$2" = "$ACER_ALVO" ]
}

trava_ligada() {
  local lido="$1" alvo="$2"
  [ "${lido:-100}" -lt 100 ] 2>/dev/null || return 1
  [ "$alvo" = nao ] || [ "$lido" = "$alvo" ]
}

carga_passou() {
  local bat="$1" lido="$2" carga corrente
  na_tomada || return 1
  [ "$(ler "$bat/status")" = Charging ] || return 1
  corrente="$(ler "$bat/current_now")"
  [ -n "$corrente" ] || corrente="$(ler "$bat/power_now")"
  [ -z "$corrente" ] || [ "$corrente" -gt 0 ] 2>/dev/null || return 1
  carga="$(ler "$bat/capacity")"
  [ "${carga:-0}" -gt $((lido + 1)) ] 2>/dev/null
}

rearmou_ha_pouco() { [ -n "$(find "$REARME" -mmin -5 2>/dev/null)" ]; }

interfaces_wifi() {
  local d
  for d in "$SYS"/class/net/*; do
    if [ -d "$d/wireless" ] || [ -d "$d/phy80211" ]; then echo "${d##*/}"; fi
  done
}

interfaces_cabo() {
  local d
  for d in "$SYS"/class/net/*; do
    [ -e "$d/device" ] || continue
    [ -d "$d/wireless" ] || [ -d "$d/phy80211" ] && continue
    [ "$(ler "$d/type")" = 1 ] && echo "${d##*/}"
  done
}

placa_wifi() {
  local i primeira=""
  for i in $(interfaces_wifi); do
    [ -z "$primeira" ] && primeira="$i"
    if [ "$(ler "$SYS/class/net/$i/operstate")" = up ]; then echo "$i"; return 0; fi
  done
  [ -n "$primeira" ] && echo "$primeira"
}

placa_cabo() {
  local i primeira=""
  for i in $(interfaces_cabo); do
    [ -z "$primeira" ] && primeira="$i"
    if [ "$(ler "$SYS/class/net/$i/carrier")" = 1 ]; then echo "$i"; return 0; fi
  done
  [ -n "$primeira" ] && echo "$primeira"
}

economia_wifi() {
  local saida=""
  if tem iw; then
    saida="$(iw dev "$1" get power_save 2>/dev/null)"
    case "$saida" in
      *"Power save: on"*) echo on; return ;;
      *"Power save: off"*) echo off; return ;;
    esac
  fi
  if tem iwconfig; then
    saida="$(iwconfig "$1" 2>/dev/null)"
    case "$saida" in
      *"Power Management:on"*) echo on ;;
      *"Power Management:off"*) echo off ;;
    esac
  fi
}

desligar_economia_wifi() {
  if tem iw; then iw dev "$1" set power_save off >/dev/null 2>&1
  elif tem iwconfig; then iwconfig "$1" power off >/dev/null 2>&1
  fi
}

economia_do_networkmanager() {
  tem NetworkManager || return 0
  NetworkManager --print-config 2>/dev/null | awk '
    /^\[/ { secao = $0; next }
    secao == "[connection]" && /^wifi\.powersave[ \t]*=/ { sub(/^[^=]*=[ \t]*/, ""); valor = $0 }
    END { if (valor != "") print valor }'
}

eee_cabo() {
  local saida
  saida="$(ethtool --show-eee "$1" 2>&1)" || { echo sem-suporte; return; }
  case "$saida" in
    *"EEE status: disabled"*|*"EEE enabled: no"*) echo off ;;
    *"EEE status: enabled"*|*"EEE enabled: yes"*) echo on ;;
    *) echo sem-suporte ;;
  esac
}

tem_powerd() { tem systemctl && systemctl cat "$POWERD" >/dev/null 2>&1; }

limite_gpu() {
  tem nvidia-smi || return
  nvidia-smi --query-gpu=enforced.power.limit,power.max_limit --format=csv,noheader,nounits 2>/dev/null | head -1 \
    | awk -F', *' 'NF >= 2 && $1 + 0 > 0 { printf "%g/%g W\n", $1, $2 }'
}

estado() {
  local bat mec alvo lido trava placa economia velocidade carrier limite
  alvo="$(alvo_da_trava)"
  if bat="$(bateria_dir)"; then
    mec="$(mecanismo "$bat")"
    if [ -z "$mec" ] || ! pode_o_alvo "$mec" "$alvo"; then
      trava=sem-suporte
    else
      lido="$(limite_lido "$bat" "$mec")"
      if ! trava_ligada "$lido" "$alvo"; then trava=livre
      elif carga_passou "$bat" "$lido"; then trava=furada
      else trava=trava80
      fi
    fi
    echo "bateria=$trava"
    echo "bateria_carga=$(ler "$bat/capacity")"
    echo "bateria_status=$(ler "$bat/status")"
  fi

  placa="$(placa_wifi)"
  if [ -n "$placa" ]; then
    if [ "$(ler "$SYS/class/net/$placa/operstate")" = up ]; then
      economia="$(economia_wifi "$placa")"
      [ -n "$economia" ] && echo "wifi=$economia"
    else
      echo "wifi=desconectado"
    fi
    echo "wifi_placa=$placa"
  fi

  placa="$(placa_cabo)"
  if [ -n "$placa" ]; then
    carrier="$(ler "$SYS/class/net/$placa/carrier")"
    velocidade="$(ler "$SYS/class/net/$placa/speed")"
    if [ "$carrier" = 1 ] && [ "${velocidade:-0}" -gt 0 ] 2>/dev/null; then echo "cabo=$velocidade"; else echo "cabo=desligado"; fi
    echo "cabo_eee=$(eee_cabo "$placa")"
  fi

  if [ -n "${bat:-}" ] && tem_powerd; then
    if systemctl is-active --quiet "$POWERD"; then echo "gpu_boost=on"; else echo "gpu_boost=off"; fi
    limite="$(limite_gpu)"
    [ -n "$limite" ] && echo "gpu_limite=$limite"
  fi
  return 0
}

escrever_limite() {
  local bat="$1" mec="$2" valor="$3"
  case "$mec" in
    kernel) echo "$valor" >"$bat/charge_control_end_threshold" 2>/dev/null ;;
    acer) if [ "$valor" -lt 100 ]; then echo 1 >"$ACER_SAUDE" 2>/dev/null; else echo 0 >"$ACER_SAUDE" 2>/dev/null; fi ;;
  esac
}

baixar_o_inicio() {
  local bat="$1" alvo="$2" inicio
  [ -r "$bat/charge_control_start_threshold" ] || return 0
  inicio="$(ler "$bat/charge_control_start_threshold")"
  [ "${inicio:-0}" -ge "$alvo" ] 2>/dev/null || return 0
  echo $((alvo - 5)) >"$bat/charge_control_start_threshold" 2>/dev/null
}

aplicar_bateria() {
  local bat mec alvo lido
  [ "$(alvo_da_trava)" = nao ] && return 0
  alvo="$(alvo_da_trava)"
  bat="$(bateria_dir)" || return 0
  mec="$(mecanismo "$bat")"
  [ -n "$mec" ] && pode_o_alvo "$mec" "$alvo" || return 0
  lido="$(limite_lido "$bat" "$mec")"
  if [ "$lido" = "$alvo" ]; then
    [ "$alvo" -lt 100 ] && carga_passou "$bat" "$lido" || return 0
    rearmou_ha_pouco && return 0
    { : >"$REARME"; } 2>/dev/null
    escrever_limite "$bat" "$mec" 100
    escrever_limite "$bat" "$mec" "$alvo"
    if [ "$(limite_lido "$bat" "$mec")" = "$alvo" ]; then mudou "bateria: trava de $alvo% furada, rearmada"; else falha "bateria: a trava não voltou para $alvo%"; fi
    return 0
  fi
  baixar_o_inicio "$bat" "$alvo"
  escrever_limite "$bat" "$mec" "$alvo"
  if [ "$(limite_lido "$bat" "$mec")" = "$alvo" ]; then
    if [ "$alvo" = 100 ]; then mudou "bateria: trava desligada"; else mudou "bateria: trava de $alvo% ligada"; fi
  else
    falha "bateria: o limite não foi para $alvo%"
  fi
}

aplicar_gpu() {
  [ "$(chave_sim_nao ENERGIA_GPU_BOOST)" = sim ] || return 0
  bateria_dir >/dev/null && tem_powerd || return 0
  if ! systemctl is-enabled --quiet "$POWERD" 2>/dev/null; then
    if systemctl enable "$POWERD" >/dev/null 2>&1; then mudou "gpu: nvidia-powerd habilitado"; else falha "gpu: enable do nvidia-powerd"; fi
  fi
  if ! systemctl is-active --quiet "$POWERD"; then
    if systemctl start "$POWERD" >/dev/null 2>&1; then mudou "gpu: nvidia-powerd ligado"; else falha "gpu: start do nvidia-powerd"; fi
  fi
}

aplicar_networkmanager() {
  tem NetworkManager || return 0
  [ "$(economia_do_networkmanager)" = 2 ] && return 0
  printf '[connection]\nwifi.powersave=2\n' >"$NM_DROPIN" 2>/dev/null || { falha "wifi: $NM_DROPIN"; return; }
  tem nmcli && nmcli general reload conf >/dev/null 2>&1
  if [ "$(economia_do_networkmanager)" = 2 ]; then mudou "wifi: wifi.powersave=2 em ${NM_DROPIN##*/}"; else falha "wifi: outro arquivo do NetworkManager vence o ${NM_DROPIN##*/}"; fi
}

aplicar_wifi() {
  local placa
  [ "$(chave_sim_nao ENERGIA_WIFI)" = sim ] || return 0
  aplicar_networkmanager
  placa="$(placa_wifi)"
  [ -n "$placa" ] && [ "$(ler "$SYS/class/net/$placa/operstate")" = up ] || return 0
  [ "$(economia_wifi "$placa")" = on ] || return 0
  desligar_economia_wifi "$placa"
  if [ "$(economia_wifi "$placa")" = off ]; then mudou "wifi: economia desligada em $placa"; else falha "wifi: economia segue ligada em $placa"; fi
}

aplicar_cabo() {
  local i
  [ "$(chave_sim_nao ENERGIA_CABO)" = sim ] || return 0
  tem ethtool || return 0
  for i in $(interfaces_cabo); do
    [ "$(eee_cabo "$i")" = on ] || continue
    ethtool --set-eee "$i" eee off >/dev/null 2>&1
    if [ "$(eee_cabo "$i")" = off ]; then mudou "cabo: EEE desligado em $i"; else falha "cabo: EEE segue ligado em $i"; fi
  done
}

aplicar() {
  if [ "$(id -u)" != 0 ]; then
    echo "energia: aplicar precisa de root (a ponte do MeowSystem, verbo energia-aplicar)" >&2
    return 1
  fi
  aplicar_bateria
  aplicar_gpu
  aplicar_wifi
  aplicar_cabo
  return "$falhou"
}

case "${1:-}" in
  estado) estado ;;
  aplicar) aplicar ;;
  *) echo "uso: energia.sh estado|aplicar" >&2; exit 2 ;;
esac
