#!/usr/bin/env bash
set -u
export LC_ALL=C

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ "$EUID" = 0 ]; then
  SYS=/sys
  NM_RAIZ=""
  LAR="$(sed -n 's/^lar=//p' "$AQUI/perfil" 2>/dev/null)"
  CONF="${LAR:-/nonexistent}/.config/meow/meow.conf"
  REARME=/run/meowsystem-energia-rearme
  TRAVA_ARQ=/run/meowsystem-energia.lock
  VIGIA_PAUSA=1
  VAR=/var/lib/meowsystem
  BOOT_ARQ=/proc/sys/kernel/random/boot_id
  CPUINFO=/proc/cpuinfo
  STAT=/proc/stat
  LACO=/run/meowsystem-energia-turbo
  TURBO_PAUSA=2
  TURBO_VOLTAS=""
  DIARIO=""
else
  SYS="${MEOW_ENERGIA_SYS:-/sys}"
  NM_RAIZ="${MEOW_ENERGIA_NM_RAIZ:-}"
  CONF="${MEOW_ENERGIA_CONF:-${HOME:-/nonexistent}/.config/meow/meow.conf}"
  REARME="${MEOW_ENERGIA_REARME:-/nonexistent/rearme}"
  TRAVA_ARQ="${MEOW_ENERGIA_LOCK:-/nonexistent/lock}"
  VIGIA_PAUSA="${MEOW_ENERGIA_VIGIA_PAUSA:-1}"
  VAR="${MEOW_ENERGIA_VAR:-/var/lib/meowsystem}"
  BOOT_ARQ="${MEOW_ENERGIA_BOOT:-/proc/sys/kernel/random/boot_id}"
  CPUINFO="${MEOW_ENERGIA_CPUINFO:-/proc/cpuinfo}"
  STAT="${MEOW_ENERGIA_STAT:-/proc/stat}"
  LACO="${MEOW_ENERGIA_TURBO_LACO:-/run/meowsystem-energia-turbo}"
  TURBO_PAUSA="${MEOW_ENERGIA_TURBO_PAUSA:-2}"
  TURBO_VOLTAS="${MEOW_ENERGIA_TURBO_VOLTAS:-}"
  DIARIO="${MEOW_ENERGIA_TURBO_DIARIO:-}"
fi
ESCOLHA="$VAR/energia-perfil"
RECUSA="$VAR/energia-plataforma-recusa"
TURBO_ARQ="$VAR/energia-turbo"
TURBO_CPUS=("AMD Ryzen 7 5800X ")
ACER_OPCAO="$NM_RAIZ/etc/modprobe.d/meowsystem-acer-wmi.conf"
GUID_JOGO=7A4DDFE7-5B5D-40B4-8595-4408E0CC7F56
GUID_BATERIA=79772EC5-04B1-4BFD-843C-61E7F77B6CC9
CPU="$SYS/devices/system/cpu"
PLATAFORMA="$SYS/firmware/acpi/platform_profile"
S76=com.system76.PowerDaemon
VERSAO=2
NM_DROPIN="$NM_RAIZ/etc/NetworkManager/conf.d/zz-meowsystem-wifi-powersave.conf"
NM_ANTIGO="$NM_RAIZ/etc/NetworkManager/conf.d/99-meowsystem-wifi.conf"
ACER_SAUDE="$SYS/bus/wmi/drivers/acer-wmi-battery/health_mode"
ACER_ALVO=80
POWERD=nvidia-powerd.service
NBFC_CONF="$NM_RAIZ/etc/nbfc/nbfc.json"
NBFC_DA_MAQUINA="$NM_RAIZ/usr/share/nbfc/configs"
NBFC_DERIVADAS="$NM_RAIZ/var/lib/nbfc/configs"
NBFC_SERVICO=nbfc_service.service
NBFC_FOLGA=4
NBFC_CRITICA=75
NBFC_PISO=20
PONTOS_VOLTA=7
PONTOS_TETO=95
VIGIA_TETO=6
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

arquivos_do_networkmanager() {
  local d f n
  local -A escolhido=()
  for d in "$NM_RAIZ/usr/lib/NetworkManager/conf.d" "$NM_RAIZ/run/NetworkManager/conf.d" "$NM_RAIZ/etc/NetworkManager/conf.d"; do
    for f in "$d"/*.conf; do [ -f "$f" ] && escolhido["${f##*/}"]="$f"; done
  done
  [ -f "$NM_RAIZ/etc/NetworkManager/NetworkManager.conf" ] && printf '%s\n' "$NM_RAIZ/etc/NetworkManager/NetworkManager.conf"
  for n in $(printf '%s\n' "${!escolhido[@]}" | sort); do printf '%s\n' "${escolhido[$n]}"; done
  [ -f "$NM_RAIZ/var/lib/NetworkManager/NetworkManager-intern.conf" ] && printf '%s\n' "$NM_RAIZ/var/lib/NetworkManager/NetworkManager-intern.conf"
  return 0
}

economia_do_networkmanager() {
  local arquivos=() a
  tem NetworkManager || return 0
  while IFS= read -r a; do arquivos+=("$a"); done < <(arquivos_do_networkmanager)
  [ "${#arquivos[@]}" -gt 0 ] || return 0
  awk -v placa="$(placa_wifi)" '
    function aparar(t) { sub(/^[ \t]+/, "", t); sub(/[ \t\r]+$/, "", t); return t }
    function casa(spec,    n, e, i, el, neg, acerto, r) {
      if (spec == "") return 1
      n = split(spec, e, /[;,]/); r = 0
      for (i = 1; i <= n; i++) {
        el = aparar(e[i]); neg = (el ~ /^except:/); sub(/^except:/, "", el)
        acerto = (el == "*" || el == "type:wifi" || (placa != "" && el == "interface-name:" placa))
        if (acerto && neg) return 0
        if (acerto) r = 1
      }
      return r
    }
    function avalia(nome) {
      if (!casa(m[nome, "match-device"])) return 0
      if ((nome, "wifi.powersave") in m) { print m[nome, "wifi.powersave"]; return 1 }
      return (m[nome, "stop-match"] == "yes" || m[nome, "stop-match"] == "true" || m[nome, "stop-match"] == "1")
    }
    FNR == 1 { nf++; sec = "" }
    { linha = aparar($0) }
    linha == "" || linha ~ /^[#;]/ { next }
    linha ~ /^\[.*\]$/ {
      sec = substr(linha, 2, length(linha) - 2)
      if (sec !~ /^connection/) { sec = ""; next }
      no[nf]++; onome[nf, no[nf]] = sec
      next
    }
    sec != "" && (i = index(linha, "=")) { m[sec, aparar(substr(linha, 1, i - 1))] = aparar(substr(linha, i + 1)) }
    END {
      for (f = nf; f >= 1; f--)
        for (j = 1; j <= no[f]; j++) {
          nome = onome[f, j]
          if (nome == "connection" || (nome in visto)) continue
          visto[nome] = 1
          if (avalia(nome)) exit
        }
      if (!("connection" in visto) && avalia("connection")) exit
    }' "${arquivos[@]}"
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

acer_da_casa() {
  case "$(ler "$SYS/class/dmi/id/sys_vendor")" in [Aa][Cc][Ee][Rr]*) return 0 ;; esac
  return 1
}

estado_do_acer() {
  acer_da_casa || return 0
  if [ -e "$SYS/bus/wmi/devices/$GUID_JOGO" ] && [ -e "$SYS/module/acer_wmi/parameters/predator_v4" ] && [ ! -e "$ACER_OPCAO" ]; then
    echo "acer_opcao=falta"
  fi
  if [ -e "$SYS/bus/wmi/devices/$GUID_BATERIA" ] && ! compgen -G "$SYS/class/power_supply/*/charge_control_end_threshold" >/dev/null \
     && [ ! -d "$SYS/bus/wmi/drivers/acer-wmi-battery" ]; then
    echo "acer_modulo=falta"
  fi
}

tem_powerd() { tem systemctl && systemctl cat "$POWERD" >/dev/null 2>&1; }

limite_gpu() {
  tem nvidia-smi || return
  nvidia-smi --query-gpu=enforced.power.limit,power.max_limit --format=csv,noheader,nounits 2>/dev/null | head -1 \
    | awk -F', *' 'NF >= 2 && $1 + 0 > 0 { printf "%g/%g W\n", $1, $2 }'
}

perfil_valido() { case "$1" in desempenho|equilibrado|economia) echo "$1" ;; esac; }
conf_valida() { case "$1" in desempenho|equilibrado|economia|nao) echo "$1" ;; esac; }
campo() { sed -n "s/^$1=//p" "$ESCOLHA" 2>/dev/null | head -1; }

conf_perfil() {
  local v padrao=equilibrado
  [ "$1" = tomada ] && padrao=desempenho
  v="$(conf_valida "$(valor_da_chave "ENERGIA_PERFIL_${1^^}")")"
  echo "${v:-$padrao}"
}

s76_perfil() {
  local r
  tem system76-power || return 0
  r="$(system76-power profile 2>/dev/null | sed -n 's/^Power Profile: //p' | head -1)" || return 0
  case "$r" in
    Performance) echo desempenho ;;
    Balanced) echo equilibrado ;;
    Battery) echo economia ;;
  esac
}

s76_vida() {
  local r
  tem system76-power && tem systemctl || return 0
  r="$(systemctl show -p MainPID --value "$S76.service" 2>/dev/null)"
  case "$r" in ''|*[!0-9]*) ;; *) echo "$r" ;; esac
}

s76_trocar() {
  local m
  case "$1" in desempenho) m=Performance ;; equilibrado) m=Balanced ;; economia) m=Battery ;; *) return 1 ;; esac
  tem busctl || return 1
  busctl --system call "$S76" /com/system76/PowerDaemon "$S76" "$m" >/dev/null 2>&1
}

fonte_de_energia() {
  if bateria_dir >/dev/null && ! na_tomada; then echo bateria; else echo tomada; fi
}

decidir_perfil() {
  local conf escolha escolha_conf
  F_FONTE="$(fonte_de_energia)"
  F_NOVA=0
  conf="$(conf_perfil "$F_FONTE")"
  F_ATUAL="$(s76_perfil)"
  F_VIDA="$(s76_vida)"
  escolha="$(perfil_valido "$(campo "escolha_$F_FONTE")")"
  escolha_conf="$(campo "escolha_${F_FONTE}_conf")"
  [ "$escolha_conf" = "$conf" ] || escolha=""
  if [ -n "$F_ATUAL" ] && [ "$F_ATUAL" != "$(campo ultimo_perfil)" ] && [ -n "$(campo ultimo_perfil)" ] \
     && [ "$(campo boot)" = "$(ler "$BOOT_ARQ")" ] && [ "$(campo daemon)" = "$F_VIDA" ] && [ "$(campo ultimo_fonte)" = "$F_FONTE" ]; then
    escolha="$F_ATUAL"
    F_NOVA=1
  fi
  F_CONF="$conf"
  F_ESCOLHA="$escolha"
  F_ALVO="${escolha:-}"
  [ -n "$F_ALVO" ] || [ "$conf" = nao ] || F_ALVO="$conf"
}

age() {
  if [ "$SECO" = 1 ]; then SOLTOS=$((SOLTOS + 1)); return 1; fi
  return 0
}

modo_do_cpu() {
  local driver
  driver="$(ler "$CPU/cpu0/cpufreq/scaling_driver")"
  case "$driver" in
    amd-pstate-epp) echo ativo ;;
    intel_pstate) if [ "$(ler "$CPU/intel_pstate/status")" = passive ]; then echo passivo; else echo ativo; fi ;;
    '') echo nenhum ;;
    *) echo passivo ;;
  esac
}

governor_do_perfil() {
  local disponiveis="$1" g
  case "$2:$3" in
    desempenho:*) echo performance ;;
    *:ativo) echo powersave ;;
    *) for g in schedutil ondemand conservative; do case " $disponiveis " in *" $g "*) echo "$g"; return ;; esac; done ;;
  esac
}

epp_do_perfil() {
  case "$1" in desempenho) echo performance ;; equilibrado) echo balance_performance ;; economia) echo balance_power ;; esac
}

aplicar_governor_e_epp() {
  local perfil="$1" modo p gov epp disponiveis lido n=0 m=0
  modo="$(modo_do_cpu)"
  [ "$modo" != nenhum ] || return 0
  for p in "$CPU"/cpu[0-9]*/cpufreq; do
    [ -r "$p/scaling_governor" ] || continue
    disponiveis="$(ler "$p/scaling_available_governors")"
    gov="$(governor_do_perfil "$disponiveis" "$perfil" "$modo")"
    [ -n "$gov" ] || continue
    case " $disponiveis " in *" $gov "*) ;; *) continue ;; esac
    if [ "$(ler "$p/scaling_governor")" != "$gov" ]; then
      age || continue
      echo "$gov" 2>/dev/null >"$p/scaling_governor"
      [ "$(ler "$p/scaling_governor")" = "$gov" ] && n=$((n + 1)) || falha "perfil: o governor não foi para $gov em ${p%/cpufreq}"
    fi
    [ "$modo" = ativo ] && [ -w "$p/energy_performance_preference" ] || continue
    epp="$(epp_do_perfil "$perfil")"
    case " $(ler "$p/energy_performance_available_preferences") " in *" $epp "*) ;; *) continue ;; esac
    [ "$(ler "$p/energy_performance_preference")" != "$epp" ] || continue
    [ "$gov" != performance ] || continue
    age || continue
    echo "$epp" 2>/dev/null >"$p/energy_performance_preference"
    lido="$(ler "$p/energy_performance_preference")"
    [ "$lido" = "$epp" ] && m=$((m + 1)) || falha "perfil: o EPP não foi para $epp em ${p%/cpufreq}"
  done
  [ "$n" = 0 ] || mudou "perfil: governor ${gov:-?} em $n núcleos"
  [ "$m" = 0 ] || mudou "perfil: EPP $(epp_do_perfil "$perfil") em $m núcleos"
  return 0
}

aplicar_boost() {
  local arq lig
  [ "$1" != economia ] || return 0
  if [ -e "$CPU/cpufreq/boost" ]; then arq="$CPU/cpufreq/boost"; lig=1
  elif [ -e "$CPU/intel_pstate/no_turbo" ]; then arq="$CPU/intel_pstate/no_turbo"; lig=0
  else return 0
  fi
  [ "$(ler "$arq")" != "$lig" ] || return 0
  age || return 0
  echo "$lig" 2>/dev/null >"$arq"
  if [ "$(ler "$arq")" = "$lig" ]; then mudou "perfil: boost da CPU ligado"; else falha "perfil: o boost da CPU não ligou"; fi
}

turbo_aqui() {
  local l m
  [ -r "$CPUINFO" ] || return 1
  while IFS= read -r l; do
    case "$l" in "model name"*) l="${l#*: }"; for m in "${TURBO_CPUS[@]}"; do case "$l" in "$m"*) return 0 ;; esac; done; return 1 ;; esac
  done < "$CPUINFO"
  return 1
}

turbo_do_perfil() {
  local v
  v="$(valor_da_chave "ENERGIA_TURBO_${1^^}")"
  case "$v" in sempre|medida|frio) echo "$v"; return ;; esac
  case "$1" in economia) echo frio ;; *) echo medida ;; esac
}

turbo_no_ar() {
  case "$(ler "$TURBO_ARQ")" in sempre) echo sempre ;; frio) echo frio ;; *) echo medida ;; esac
}

turbo_vivo() {
  local pid
  pid="$(ler "$LACO")"
  case "$pid" in ''|*[!0-9]*) return 1 ;; esac
  grep -qzx turbo "/proc/$pid/cmdline" 2>/dev/null && grep -qz energia "/proc/$pid/cmdline" 2>/dev/null
}

guardar_turbo() {
  local modo
  turbo_aqui || return 0
  modo="$(turbo_do_perfil "$1")"
  [ "$(ler "$TURBO_ARQ")" != "$modo" ] || return 0
  mkdir -p "$VAR" 2>/dev/null
  { echo "$modo" >"$TURBO_ARQ.novo" && mv -f "$TURBO_ARQ.novo" "$TURBO_ARQ"; } 2>/dev/null || { falha "turbo: $TURBO_ARQ"; return; }
  mudou "turbo: $modo ($1)"
}

turbo_por() {
  local p
  for p in "$CPU"/cpu[0-9]*/cpufreq/scaling_max_freq; do echo "$1" 2>/dev/null >"$p"; done
  TETO="$1"
  [ -z "$DIARIO" ] || echo "$1" >>"$DIARIO"
}

turbo_devolver() {
  local max
  max="$(ler "$CPU/cpu0/cpufreq/cpuinfo_max_freq")"
  [ -z "$max" ] || turbo_por "$max"
  rm -f "$LACO" 2>/dev/null
}

turbo() {
  local h n k="" base max piso alto modo antes="" novo cur tc ocup c u ni s i w q sq st tot o d x volta=0 fd
  local -A tudo=() ocupado=()
  if [ "$(id -u)" != 0 ]; then
    echo "energia: turbo precisa de root (a unidade meowsystem-energia-turbo)" >&2
    return 1
  fi
  turbo_aqui || return 0
  for h in "$SYS"/class/hwmon/hwmon*; do [ "$(ler "$h/name")" = k10temp ] && k="$h/temp1_input"; done
  [ -n "$k" ] || { echo "energia: turbo sem o sensor k10temp, o teto fica onde está" >&2; return 0; }
  max="$(ler "$CPU/cpu0/cpufreq/cpuinfo_max_freq")"
  base="$(ler "$CPU/cpu0/acpi_cppc/nominal_freq")"; base=$(( ${base:-3800} * 1000 ))
  [ -n "$max" ] && [ "$base" -le "$max" ] || return 0
  TETO=""
  echo "$$" 2>/dev/null >"$LACO"
  trap turbo_devolver EXIT
  trap 'exit 0' INT TERM HUP
  exec {fd}<> <(:)
  while :; do
    ocup=0
    while read -r c u ni s i w q sq st _; do
      case "$c" in
        cpu[0-9]*)
          tot=$((u + ni + s + i + w + q + sq + st)); o=$((tot - i - w)); d=$((tot - ${tudo[$c]:-$tot}))
          if [ "$d" -gt 0 ]; then x=$(( (o - ${ocupado[$c]:-$o}) * 100 / d )); [ "$x" -le "$ocup" ] || ocup=$x; fi
          tudo[$c]=$tot; ocupado[$c]=$o ;;
        intr*) break ;;
      esac
    done 2>/dev/null <"$STAT"
    tc=""; read -r tc 2>/dev/null <"$k"
    case "$tc" in ''|*[!0-9]*) tc=99 ;; *) tc=$((tc / 1000)) ;; esac
    modo=""; read -r modo 2>/dev/null <"$TURBO_ARQ"
    case "$modo" in sempre|frio) ;; *) modo=medida ;; esac
    case "$modo" in
      sempre) alto=$max; piso=$max; novo=$max ;;
      medida)
        alto=$max; piso=3200000
        if [ "$modo" != "$antes" ]; then novo=$base
        elif [ "$tc" -ge 89 ]; then novo=$((TETO - 300000))
        elif [ "$tc" -ge 85 ]; then novo=$((TETO - 100000))
        elif [ "$ocup" -le 30 ] || { [ "$ocup" -le 60 ] && [ "$TETO" -lt "$base" ]; }; then novo=$base
        elif [ "$ocup" -le 60 ]; then novo=$TETO
        elif [ "$tc" -lt 80 ]; then novo=$((TETO + 200000))
        else novo=$TETO
        fi ;;
      frio)
        alto=$base; piso=2600000
        if [ "$modo" != "$antes" ]; then novo=$base
        elif [ "$tc" -ge 82 ]; then novo=$((TETO - 300000))
        elif [ "$tc" -ge 76 ]; then novo=$((TETO - 100000))
        elif [ "$tc" -lt 72 ]; then novo=$((TETO + 200000))
        else novo=$TETO
        fi ;;
    esac
    [ "$novo" -le "$alto" ] || novo=$alto
    [ "$novo" -ge "$piso" ] || novo=$piso
    [ "$modo" = "$antes" ] || echo "turbo: $modo"
    cur=0; read -r cur 2>/dev/null <"$CPU/cpu0/cpufreq/scaling_max_freq"
    [ "$novo" = "$TETO" ] && [ "${cur:-0}" -le "$novo" ] 2>/dev/null || turbo_por "$novo"
    antes=$modo
    volta=$((volta + 1))
    [ -z "$TURBO_VOLTAS" ] || [ "$volta" -lt "$TURBO_VOLTAS" ] || break
    read -r -t "$TURBO_PAUSA" -u "$fd" _
  done
  return 0
}

destravar_frequencia() {
  local p teto max n=0
  [ "$1" != economia ] || return 0
  if turbo_aqui && [ "$(turbo_do_perfil "$1")" != sempre ] && turbo_vivo; then return 0; fi
  for p in "$CPU"/cpu[0-9]*/cpufreq; do
    teto="$(ler "$p/cpuinfo_max_freq")"
    max="$(ler "$p/scaling_max_freq")"
    [ -n "$teto" ] && [ -n "$max" ] && [ "$max" -lt "$teto" ] 2>/dev/null || continue
    age || continue
    echo "$teto" 2>/dev/null >"$p/scaling_max_freq"
    [ "$(ler "$p/scaling_max_freq")" = "$teto" ] && n=$((n + 1)) || falha "perfil: a velocidade máxima não destravou em ${p%/cpufreq}"
  done
  [ "$n" = 0 ] || mudou "perfil: velocidade máxima destravada em $n núcleos"
}

candidatas_da_plataforma() {
  case "$1" in
    desempenho) echo "performance balanced-performance balanced" ;;
    equilibrado) echo "balanced" ;;
    economia) echo "low-power quiet balanced" ;;
  esac
}

chave_da_recusa() { echo "$(ler "$BOOT_ARQ") $F_FONTE $1"; }

recusadas() {
  [ "$(sed -n 1p "$RECUSA" 2>/dev/null)" = "$(chave_da_recusa "$1")" ] || return 0
  sed -n '2,$p' "$RECUSA" 2>/dev/null
}

lembrar_recusa() {
  local antes
  antes="$(recusadas "$1")"
  mkdir -p "$VAR" 2>/dev/null
  { chave_da_recusa "$1"; [ -z "$antes" ] || echo "$antes"; echo "$2"; } 2>/dev/null >"$RECUSA.novo" && mv -f "$RECUSA.novo" "$RECUSA" 2>/dev/null
}

aplicar_plataforma() {
  local c lido escolhas recusas
  [ -e "$PLATAFORMA" ] || return 0
  escolhas="$(ler "${PLATAFORMA}_choices")"
  lido="$(ler "$PLATAFORMA")"
  recusas="$(recusadas "$1")"
  for c in $(candidatas_da_plataforma "$1"); do
    case " $escolhas " in *" $c "*) ;; *) continue ;; esac
    [ "$c" != performance ] || [ ! -d "$SYS/module/acer_wmi" ] || continue
    [ "$lido" != "$c" ] || return 0
    case $'\n'"$recusas"$'\n' in *$'\n'"$c"$'\n'*) continue ;; esac
    age || return 0
    echo "$c" 2>/dev/null >"$PLATAFORMA"
    if [ "$(ler "$PLATAFORMA")" = "$c" ]; then mudou "perfil: plataforma em $c (era ${lido:-?})"; return 0; fi
    lembrar_recusa "$1" "$c"
  done
  for c in $(candidatas_da_plataforma "$1"); do
    [ "$(ler "$PLATAFORMA")" != "$c" ] || return 0
  done
  falha "perfil: a plataforma não aceitou nenhum de $(candidatas_da_plataforma "$1")"
}

persistencia_da_nvidia() {
  tem nvidia-smi || return 0
  local lido
  lido="$(nvidia-smi --query-gpu=persistence_mode --format=csv,noheader 2>/dev/null | head -1)"
  echo "${lido,,}"
}

aplicar_persistencia() {
  local lido
  [ "$(chave_sim_nao ENERGIA_GPU_PERSISTENTE)" = sim ] || return 0
  lido="$(persistencia_da_nvidia)"
  [ -n "$lido" ] && [ "$lido" != enabled ] || return 0
  age || return 0
  nvidia-smi -pm 1 >/dev/null 2>&1
  if [ "$(persistencia_da_nvidia)" = enabled ]; then mudou "gpu: persistência da NVIDIA ligada"; else falha "gpu: a persistência da NVIDIA não ligou"; fi
}

nbfc_escolhida() { sed -n 's/.*"SelectedConfigId"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$NBFC_CONF" 2>/dev/null | head -1; }

nbfc_da_maquina() {
  local nome
  nome="$(nbfc_escolhida)"
  echo "${nome%% (Meow *}"
}

nbfc_arquivo() {
  local d
  for d in "$NBFC_DERIVADAS" "$NBFC_DA_MAQUINA"; do
    [ ! -f "$d/$1.json" ] || { echo "$d/$1.json"; return 0; }
  done
  return 1
}

cuida_da_ventoinha() {
  local nome
  tem nbfc && tem python3 && tem systemctl || return 1
  nome="$(nbfc_da_maquina)"
  [ -n "$nome" ] && nbfc_arquivo "$nome" >/dev/null || return 1
  systemctl is-active --quiet "$NBFC_SERVICO"
}

curva_do_perfil() {
  local v
  v="$(valor_da_chave "ENERGIA_CURVA_${1^^}")"
  case "$v" in original|moderada|silenciosa) echo "$v"; return ;; esac
  case "$1" in desempenho) echo original ;; equilibrado) echo moderada ;; economia) echo silenciosa ;; esac
}

curva_no_ar() {
  case "$(nbfc_escolhida)" in
    *" (Meow moderada)") echo moderada ;;
    *" (Meow silenciosa)") echo silenciosa ;;
    *) echo original ;;
  esac
}

pontos_de_fabrica() {
  case "$1" in
    moderada) echo "35,55:50,65:70,75:85,82:100" ;;
    silenciosa) echo "20,60:35,70:55,78:75,84:100" ;;
  esac
}

volta_de_fabrica() { case "$1" in silenciosa) echo 8 ;; *) echo "$PONTOS_VOLTA" ;; esac; }

validar_pontos() {
  local bruto="$1" piso="$2" teto="$3" par t g t_antes=0 g_antes saida
  local -a pares=()
  case "$bruto" in *[!0-9,:]*) echo "só valem dígitos, vírgula e dois-pontos"; return 1 ;; esac
  [[ "$bruto" =~ ^[0-9]{1,3}(,[0-9]{1,3}:[0-9]{1,3})+$ ]] || { echo "a forma é piso,temperatura:giro,temperatura:giro"; return 1; }
  IFS=, read -r -a pares <<< "$bruto"
  [ "${#pares[@]}" -ge 3 ] && [ "${#pares[@]}" -le 7 ] || { echo "são de 2 a 6 pontos além do piso"; return 1; }
  g_antes=$((10#${pares[0]}))
  [ "$g_antes" -ge "$piso" ] && [ "$g_antes" -le 100 ] || { echo "o piso de giro vai de $piso a 100 (veio $g_antes)"; return 1; }
  saida="$g_antes"
  for par in "${pares[@]:1}"; do
    t=$((10#${par%:*})); g=$((10#${par#*:}))
    [ "$t" -ge 30 ] && [ "$t" -le "$PONTOS_TETO" ] || { echo "a temperatura vai de 30 a $PONTOS_TETO (veio $t)"; return 1; }
    [ "$t" -gt "$t_antes" ] || { echo "a temperatura tem de subir a cada ponto ($t depois de $t_antes)"; return 1; }
    [ "$g" -le 100 ] || { echo "o giro vai até 100 (veio $g)"; return 1; }
    [ "$g" -ge "$g_antes" ] || { echo "o giro não pode descer ($g depois de $g_antes)"; return 1; }
    saida="$saida,$t:$g"; t_antes=$t; g_antes=$g
  done
  [ "$g_antes" = 100 ] || { echo "o último ponto tem de ser 100% de giro (veio $g_antes)"; return 1; }
  [ "$t_antes" -le "$teto" ] || { echo "os 100% têm de chegar até $teto °C nesta máquina (vieram a $t_antes)"; return 1; }
  echo "$saida"
}

teto_dos_pontos() {
  local critica
  critica="$(sed -n ':a;$!{N;ba};s/.*"CriticalTemperature"[[:space:]]*:[[:space:]]*\([0-9]\{1,3\}\).*/\1/p' "$(nbfc_arquivo "$(nbfc_da_maquina)")" 2>/dev/null)"
  echo $(( ${critica:-$NBFC_CRITICA} - NBFC_FOLGA ))
}

pontos_da_curva() {
  local v
  P_PONTOS="$(pontos_de_fabrica "$1")"; P_VOLTA="$(volta_de_fabrica "$1")"; P_MOTIVO=""
  v="$(valor_da_chave "ENERGIA_PONTOS_${1^^}")"
  [ -n "$v" ] || return 0
  if v="$(validar_pontos "$v" "$NBFC_PISO" "$2")"; then P_PONTOS="$v"; P_VOLTA="$PONTOS_VOLTA"; else P_MOTIVO="$v"; fi
}

derivar_curva() {
  python3 -I - "$1" "$2" "$3" "$NBFC_FOLGA" "$NBFC_CRITICA" 2>/dev/null <<'FIM'
import json, sys
FOLGA, CRITICA_DO_NBFC = int(sys.argv[4]), int(sys.argv[5])
with open(sys.argv[1], encoding="utf-8") as arquivo:
    config = json.load(arquivo)
piso, *pontos = sys.argv[2].split(",")
curva = [(0, 0, int(piso))]
for ponto in pontos:
    sobe, giro = map(int, ponto.split(":"))
    curva.append((sobe, sobe - int(sys.argv[3]), giro))
desce = max(0, curva[-1][0] - (config.get("CriticalTemperature", CRITICA_DO_NBFC) - FOLGA))
if curva[1][1] - desce <= 0 or not config["FanConfigurations"]:
    sys.exit(1)
config["LegacyTemperatureThresholdsBehaviour"] = True
config["CriticalTemperatureOffset"] = FOLGA
for ventoinha in config["FanConfigurations"]:
    ventoinha["TemperatureThresholds"] = [
        {"UpThreshold": max(0, sobe - desce), "DownThreshold": max(0, volta - desce), "FanSpeed": float(giro)}
        for sobe, volta, giro in curva
    ]
print(json.dumps(config, ensure_ascii=False, indent=1))
FIM
}

trocar_ventoinha() {
  nbfc config -s "$1" >/dev/null 2>&1 || return 1
  systemctl reset-failed "$NBFC_SERVICO" >/dev/null 2>&1
  systemctl restart "$NBFC_SERVICO" >/dev/null 2>&1
  [ "$(nbfc_escolhida)" = "$1" ] && systemctl is-active --quiet "$NBFC_SERVICO"
}

aplicar_ventoinha() {
  local curva base nome arq novo="" igual=1 teto c
  cuida_da_ventoinha || return 0
  curva="$(curva_do_perfil "$1")"
  base="$(nbfc_da_maquina)"
  nome="$base"
  teto="$(teto_dos_pontos)"
  if [ "$SECO" = 0 ]; then
    for c in moderada silenciosa; do
      pontos_da_curva "$c" "$teto"
      [ -z "$P_MOTIVO" ] || falha "ventoinha: ENERGIA_PONTOS_${c^^} recusada: $P_MOTIVO"
    done
  fi
  if [ "$curva" != original ]; then
    nome="$base (Meow $curva)"
    arq="$NBFC_DERIVADAS/$nome.json"
    pontos_da_curva "$curva" "$teto"
    novo="$(derivar_curva "$(nbfc_arquivo "$base")" "$P_PONTOS" "$P_VOLTA")"
    [ -n "$novo" ] || { falha "ventoinha: a config $base não deu a curva $curva"; return; }
    [ "$(ler "$arq")" = "$novo" ] || igual=0
  fi
  [ "$igual" = 0 ] || [ "$(nbfc_escolhida)" != "$nome" ] || return 0
  age || return 0
  if [ "$igual" = 0 ]; then
    mkdir -p "$NBFC_DERIVADAS" 2>/dev/null
    printf '%s\n' "$novo" 2>/dev/null >"$arq.novo" && mv -f "$arq.novo" "$arq" 2>/dev/null || { falha "ventoinha: $arq"; return; }
  fi
  if trocar_ventoinha "$nome"; then mudou "ventoinha: curva $curva ($1)"; return 0; fi
  trocar_ventoinha "$base"
  falha "ventoinha: o NBFC não subiu com a curva $curva, voltou à da máquina"
}

pontos() {
  local teto="$PONTOS_TETO" v
  case "${1:-}" in
    moderada|silenciosa) ;;
    *) echo "energia: os pontos são da curva moderada ou da silenciosa" >&2; return 2 ;;
  esac
  if cuida_da_ventoinha; then teto="$(teto_dos_pontos)"; fi
  if [ "$#" -ge 2 ]; then
    v="$(validar_pontos "${2//[[:space:]]/}" "$NBFC_PISO" "$teto")" || { echo "energia: pontos recusados: $v" >&2; return 1; }
    echo "$v"
    return 0
  fi
  pontos_da_curva "$1" "$teto"
  echo "$P_PONTOS"
  [ -z "$P_MOTIVO" ] || { echo "energia: ENERGIA_PONTOS_${1^^} recusada: $P_MOTIVO" >&2; return 1; }
}

devolver_ventoinha() {
  local base
  if [ "$(id -u)" != 0 ]; then
    echo "energia: ventoinha-original precisa de root" >&2
    return 1
  fi
  if [ "$(curva_no_ar)" != original ]; then
    base="$(nbfc_da_maquina)"
    if cuida_da_ventoinha; then trocar_ventoinha "$base"; else nbfc config -s "$base" >/dev/null 2>&1; fi
    if [ "$(nbfc_escolhida)" = "$base" ]; then mudou "ventoinha: curva original da máquina"; else falha "ventoinha: a config $base não voltou"; return 1; fi
  fi
  rm -f "$NBFC_DERIVADAS"/*" (Meow moderada).json" "$NBFC_DERIVADAS"/*" (Meow silenciosa).json"
}

guardar_perfil() {
  local novo et etc eb ebc
  et="$(perfil_valido "$(campo escolha_tomada)")"; etc="$(conf_valida "$(campo escolha_tomada_conf)")"
  eb="$(perfil_valido "$(campo escolha_bateria)")"; ebc="$(conf_valida "$(campo escolha_bateria_conf)")"
  if [ "$F_FONTE" = tomada ]; then et="$F_ESCOLHA"; etc="$F_CONF"; else eb="$F_ESCOLHA"; ebc="$F_CONF"; fi
  novo="$(printf 'boot=%s\ndaemon=%s\nultimo_fonte=%s\nultimo_perfil=%s\nescolha_tomada=%s\nescolha_tomada_conf=%s\nescolha_bateria=%s\nescolha_bateria_conf=%s\n' \
    "$(ler "$BOOT_ARQ")" "$F_VIDA" "$F_FONTE" "$F_ATUAL" "$et" "$etc" "$eb" "$ebc")"
  [ "$(ler "$ESCOLHA")" != "$novo" ] || return 0
  mkdir -p "$VAR" 2>/dev/null
  printf '%s\n' "$novo" 2>/dev/null >"$ESCOLHA.novo" && mv -f "$ESCOLHA.novo" "$ESCOLHA" 2>/dev/null || falha "perfil: não consegui guardar a escolha em $ESCOLHA"
}

perfil_rodar() {
  local ef novo
  SECO="$1"; SOLTOS=0; GERENCIA=0
  decidir_perfil
  [ -z "$F_ATUAL" ] || GERENCIA=1
  compgen -G "$CPU/cpu[0-9]*/cpufreq/scaling_governor" >/dev/null && GERENCIA=1
  [ -e "$PLATAFORMA" ] && GERENCIA=1
  if [ "$F_NOVA" = 1 ] && [ "$SECO" = 0 ]; then mudou "perfil: a escolha do applet ($F_ATUAL, na $F_FONTE) fica guardada"; fi
  if [ -n "$F_ALVO" ]; then
    if [ -n "$F_ATUAL" ] && [ "$F_ATUAL" != "$F_ALVO" ] && age; then
      s76_trocar "$F_ALVO"
      novo="$(s76_perfil)"
      if [ "$novo" = "$F_ALVO" ]; then mudou "perfil: $F_ALVO no system76-power (era $F_ATUAL)"; else falha "perfil: o system76-power não foi para $F_ALVO (ficou ${novo:-?})"; fi
      F_ATUAL="$novo"
    fi
    aplicar_governor_e_epp "$F_ALVO"
    aplicar_boost "$F_ALVO"
    aplicar_plataforma "$F_ALVO"
  fi
  ef="${F_ALVO:-$F_ATUAL}"
  [ -z "$ef" ] || [ "$SECO" = 1 ] || guardar_turbo "$ef"
  [ -z "$F_ATUAL" ] || [ -z "$ef" ] || destravar_frequencia "$ef"
  [ -z "$ef" ] || aplicar_ventoinha "$ef"
  aplicar_persistencia
  if [ "$SECO" = 0 ] && [ -n "$F_ATUAL" ]; then guardar_perfil; fi
  return 0
}

estado() {
  local bat mec alvo lido trava placa economia velocidade carrier limite perfil teto curva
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

  estado_do_acer
  perfil_rodar 1
  [ -z "$F_ATUAL" ] || echo "perfil=$F_ATUAL"
  [ ! -e "$PLATAFORMA" ] || echo "plataforma=$(ler "$PLATAFORMA")"
  if [ "$GERENCIA" = 1 ] || [ "$SOLTOS" -gt 0 ]; then
    [ -z "$F_ALVO" ] || echo "perfil_alvo=$F_ALVO"
    if [ "$SOLTOS" -gt 0 ]; then echo "perfil_solto=sim"; else echo "perfil_solto=nao"; fi
  fi

  if cuida_da_ventoinha; then
    echo "ventoinha=$(curva_no_ar)"
    for perfil in desempenho equilibrado economia; do echo "ventoinha_$perfil=$(curva_do_perfil "$perfil")"; done
    teto="$(teto_dos_pontos)"
    for curva in moderada silenciosa; do pontos_da_curva "$curva" "$teto"; echo "curva_$curva=$P_PONTOS"; done
  fi

  if turbo_aqui; then
    if turbo_vivo; then echo "turbo=$(turbo_no_ar)"; else echo "turbo=sempre"; fi
    for perfil in desempenho equilibrado economia; do echo "turbo_$perfil=$(turbo_do_perfil "$perfil")"; done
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

conteudo_do_drop_in() { printf '[connection.meowsystem-wifi-powersave]\nmatch-device=type:wifi\nwifi.powersave=2\n'; }
conteudo_do_drop_in_antigo() { printf '[connection]\nwifi.powersave=2\n'; }

aplicar_networkmanager() {
  local recarregar=0
  tem NetworkManager || return 0
  if [ -f "$NM_ANTIGO" ] && [ "$(ler "$NM_ANTIGO")" = "$(conteudo_do_drop_in_antigo)" ]; then
    rm -f "$NM_ANTIGO" 2>/dev/null || { falha "wifi: $NM_ANTIGO"; return; }
    mudou "wifi: removido o ${NM_ANTIGO##*/} antigo do Meow"
    recarregar=1
  fi
  if [ "$(economia_do_networkmanager)" != 2 ]; then
    if [ "$(ler "$NM_DROPIN")" != "$(conteudo_do_drop_in)" ]; then
      conteudo_do_drop_in >"$NM_DROPIN" 2>/dev/null || { falha "wifi: $NM_DROPIN"; return; }
      recarregar=1
    fi
    [ "$recarregar" = 1 ] && tem nmcli && nmcli general reload conf >/dev/null 2>&1
    recarregar=0
    if [ "$(economia_do_networkmanager)" = 2 ]; then mudou "wifi: wifi.powersave=2 em ${NM_DROPIN##*/}"; else falha "wifi: outro arquivo do NetworkManager vence o ${NM_DROPIN##*/}"; fi
  fi
  [ "$recarregar" = 1 ] && tem nmcli && nmcli general reload conf >/dev/null 2>&1
  return 0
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
  if tem flock && { exec 9>>"$TRAVA_ARQ"; } 2>/dev/null; then
    flock -w 120 9 || { echo "energia: FALHOU outra passada do aplicar segura a vez há 2 minutos" >&2; return 1; }
  fi
  aplicar_bateria
  perfil_rodar 0
  aplicar_gpu
  aplicar_wifi
  aplicar_cabo
  return "$falhou"
}

vigiar() {
  local linha janela=0 n=0 agora
  if [ "$(id -u)" != 0 ]; then
    echo "energia: vigiar precisa de root (a unidade meowsystem-energia-vigia)" >&2
    return 1
  fi
  tem system76-power && tem dbus-monitor || return 0
  while IFS= read -r linha; do
    case "$linha" in *"member=PowerProfileSwitch"*) ;; *) continue ;; esac
    while IFS= read -r -t "$VIGIA_PAUSA" linha; do :; done
    printf -v agora '%(%s)T' -1
    if [ $((agora - janela)) -ge 60 ]; then janela="$agora"; n=0; fi
    n=$((n + 1))
    [ "$n" -le "$VIGIA_TETO" ] || continue
    ( aplicar ) </dev/null || true
  done < <(dbus-monitor --system "type='signal',interface='$S76',member='PowerProfileSwitch'" 2>/dev/null)
  return 1
}

case "${1:-}" in
  estado) estado ;;
  aplicar) aplicar ;;
  vigiar) vigiar; exit $? ;;
  versao) echo "$VERSAO" ;;
  trava) alvo_da_trava ;;
  ventoinha-original) devolver_ventoinha; exit $? ;;
  pontos) shift; pontos "$@"; exit $? ;;
  turbo) turbo; exit $? ;;
  turbo-aqui) turbo_aqui; exit $? ;;
  turbo-devolver)
    if [ "$(id -u)" != 0 ]; then echo "energia: turbo-devolver precisa de root" >&2; exit 1; fi
    if turbo_aqui; then turbo_devolver; fi ;;
  *) echo "uso: energia.sh estado|aplicar|vigiar|versão|trava|ventoinha-original|pontos <curva> [<pontos>]|turbo|turbo-aqui|turbo-devolver" >&2; exit 2 ;;
esac
