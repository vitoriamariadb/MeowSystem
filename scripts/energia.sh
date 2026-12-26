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
  VENTO_LACO=/run/meowsystem-energia-ventoinha
  VENTO_PAUSA=2
  VENTO_VOLTAS=""
  PROVAS=/run/meowsystem-ventoinha-provas
  PROVA_ESPERA=20
  PROVA_ASSENTA=20
  ENSAIO_VOLTAS=300
  ENSAIO_DIZ=30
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
  VENTO_LACO="${MEOW_ENERGIA_VENTO_LACO:-/run/meowsystem-energia-ventoinha}"
  VENTO_PAUSA="${MEOW_ENERGIA_VENTO_PAUSA:-2}"
  VENTO_VOLTAS="${MEOW_ENERGIA_VENTO_VOLTAS:-}"
  PROVAS="${MEOW_ENERGIA_VENTO_PROVAS:-/run/meowsystem-ventoinha-provas}"
  PROVA_ESPERA="${MEOW_ENERGIA_VENTO_ESPERA:-20}"
  PROVA_ASSENTA="${MEOW_ENERGIA_VENTO_ASSENTA:-20}"
  ENSAIO_VOLTAS="${MEOW_ENERGIA_VENTO_ENSAIO_VOLTAS:-300}"
  ENSAIO_DIZ="${MEOW_ENERGIA_VENTO_ENSAIO_DIZ:-30}"
fi
ESCOLHA="$VAR/energia-perfil"
RECUSA="$VAR/energia-plataforma-recusa"
TURBO_ARQ="$VAR/energia-turbo"
MAPA="$VAR/ventoinha-mapa"
CURVA_ARQ="$VAR/ventoinha-curva"
VENTO_RECUSA="$VAR/ventoinha-recusa"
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
PWM_PISO=40
PWM_FOLGA=10
PWM_LIMITE=90
PWM_TETO=5
PWM_SOLTA=15
PWM_ESPERA=15
PWM_ACOMODA=10
PWM_RPM=200
PWM_MEIO=128
PWM_ALHEIOS=" amdgpu radeon nouveau nvidia i915 xe "
PROVA_QUENTE=60
PROVA_PASSO=25
PROVA_MUDA=15
PROVA_VALORES="140 115 153 102"
PROVA_PAR="102 153"
VENTO_DIZ=""
V_PASSOU=0
M_FALTA=""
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

acer_pwm() {
  local v
  v="$(valor_da_chave ENERGIA_ACER_PWM)"
  [[ "$v" =~ ^0x[0-9a-fA-F]{1,5}$ ]] || return 0
  (( (v & 0x1C00) == 0x1C00 )) || return 0
  echo "$v"
}

acer_opcao_esperada() {
  local m
  m="$(acer_pwm)"
  if [ -n "$m" ] && [ -e "$SYS/module/acer_wmi/parameters/force_caps" ]; then
    echo "options acer_wmi predator_v4=1 force_caps=$m"
  else
    echo "options acer_wmi predator_v4=1"
  fi
}

estado_do_acer() {
  acer_da_casa || return 0
  if [ -e "$SYS/bus/wmi/devices/$GUID_JOGO" ] && [ -e "$SYS/module/acer_wmi/parameters/predator_v4" ] \
     && [ "$(ler "$ACER_OPCAO")" != "$(acer_opcao_esperada)" ]; then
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

nbfc_cuida() {
  local nome
  tem nbfc && tem python3 && tem systemctl || return 1
  nome="$(nbfc_da_maquina)"
  [ -n "$nome" ] && nbfc_arquivo "$nome" >/dev/null || return 1
  systemctl is-active --quiet "$NBFC_SERVICO"
}

caminho_do_hwmon() {
  local p raiz
  p="$(cd -P "$1" 2>/dev/null && pwd)" && raiz="$(cd -P "$SYS" 2>/dev/null && pwd)" || return 1
  p="${p#"$raiz"/}"
  echo "${p%/hwmon/hwmon*}"
}

hwmon_do_mapa() {
  local h nome
  for h in "$SYS"/class/hwmon/hwmon*; do
    nome=""; read -r nome 2>/dev/null <"$h/name"
    [ "$nome" = "$1" ] && [ "$(caminho_do_hwmon "$h")" = "$2" ] || continue
    echo "$h"
    return 0
  done
  return 1
}

mapa_ler() {
  local k v f n=0 nome taco sinal papel valor modo resto chip cam arq dir vent=0
  local -a fontes=() canais=()
  M_CHIP=""; M_CAMINHO=""; M_CLASSE=""; M_LIMITE="$PWM_LIMITE"; M_FEITO=""; M_DIR=""; M_FALTA=""
  M_FONTES=(); M_CANAIS=(); M_TACO=(); M_SINAL=(); M_PAPEL=(); M_VALOR=(); M_MODO=()
  [ -f "$MAPA" ] && [ ! -L "$MAPA" ] || return 1
  while IFS='=' read -r k v; do
    case "$k" in
      chip) M_CHIP="$v" ;;
      caminho) M_CAMINHO="$v" ;;
      classe) M_CLASSE="$v" ;;
      limite) M_LIMITE="$v" ;;
      feito) M_FEITO="$v" ;;
      fonte) fontes+=("$v") ;;
      canal) canais+=("$v") ;;
    esac
  done 2>/dev/null <"$MAPA"
  case "$M_CHIP" in ''|*[!A-Za-z0-9_-]*) return 1 ;; esac
  case "$M_CAMINHO" in ''|*[!A-Za-z0-9_.:/@-]*) return 1 ;; esac
  case "$M_FEITO" in ''|*[!A-Za-z0-9_.:-]*) return 1 ;; esac
  case "$M_CLASSE" in desktop|notebook) ;; *) return 1 ;; esac
  case "$M_LIMITE" in ''|*[!0-9]*|????*) return 1 ;; esac
  M_LIMITE=$((10#$M_LIMITE))
  [ "$M_LIMITE" -ge 60 ] && [ "$M_LIMITE" -le 115 ] || return 1
  M_DIR="$(hwmon_do_mapa "$M_CHIP" "$M_CAMINHO")" || { M_FALTA=chip; return 1; }
  for v in "${canais[@]}"; do
    read -r nome taco sinal papel valor modo resto <<<"$v"
    case "$nome" in pwm[1-9]) ;; *) return 1 ;; esac
    case " ${M_CANAIS[*]} " in *" $nome "*) return 1 ;; esac
    case "$taco" in -) ;; fan[1-9]_input) [ -e "$M_DIR/$taco" ] || return 1 ;; *) return 1 ;; esac
    case "$sinal" in normal|invertido) ;; *) return 1 ;; esac
    case "$papel" in ventoinha) vent=1 ;; bomba|nao-provado) ;; *) return 1 ;; esac
    case "$valor" in ''|*[!0-9]*|????*) return 1 ;; esac
    valor=$((10#$valor))
    [ "$valor" -le 255 ] || return 1
    case "$modo" in [0-9]) ;; *) return 1 ;; esac
    [ -z "$resto" ] && [ -e "$M_DIR/$nome" ] && [ -e "$M_DIR/${nome}_enable" ] || return 1
    M_CANAIS+=("$nome"); M_TACO+=("$taco"); M_SINAL+=("$sinal"); M_PAPEL+=("$papel"); M_VALOR+=("$valor"); M_MODO+=("$modo")
  done
  [ "$vent" = 1 ] || return 1
  for f in "$M_DIR"/pwm[0-9]; do
    [ -e "$f" ] || continue
    n=$((n + 1))
    case " ${M_CANAIS[*]} " in *" ${f##*/} "*) ;; *) return 1 ;; esac
  done
  [ "$n" = "${#M_CANAIS[@]}" ] || return 1
  [ "${1:-}" != canais ] || return 0
  for v in "${fontes[@]}"; do
    read -r chip cam arq resto <<<"$v"
    case "$arq" in temp[0-9]_input|temp[0-9][0-9]_input) ;; *) return 1 ;; esac
    [ -z "$resto" ] || return 1
    dir="$M_DIR"
    if [ "$chip" != "$M_CHIP" ] || [ "$cam" != "$M_CAMINHO" ]; then dir="$(hwmon_do_mapa "$chip" "$cam")" || { M_FALTA=sensor; return 1; }; fi
    [ -e "$dir/$arq" ] || return 1
    M_FONTES+=("$dir/$arq")
  done
  [ "${#M_FONTES[@]}" -gt 0 ]
}

qual_tipo() {
  TIPO=""
  if nbfc_cuida; then TIPO=nbfc; elif mapa_ler; then TIPO=pwm; fi
  [ -n "$TIPO" ]
}

tipo_da_ventoinha() { qual_tipo && echo "$TIPO"; }

cuida_da_ventoinha() { qual_tipo; }

curva_do_perfil() {
  local v
  v="$(valor_da_chave "ENERGIA_CURVA_${1^^}")"
  case "$v" in original|forte|moderada|silenciosa) echo "$v"; return ;; esac
  case "$1" in desempenho) echo forte ;; equilibrado) echo moderada ;; economia) echo silenciosa ;; esac
}

curva_no_ar() {
  case "$(nbfc_escolhida)" in
    *" (Meow forte)") echo forte ;;
    *" (Meow moderada)") echo moderada ;;
    *" (Meow silenciosa)") echo silenciosa ;;
    *) echo original ;;
  esac
}

pontos_de_fabrica() {
  case "${2:-nbfc}:$1" in
    pwm:forte) echo "50,58:65,64:85,70:100" ;;
    pwm:moderada) echo "45,62:60,68:80,75:100" ;;
    pwm:silenciosa) echo "40,62:50,68:65,75:85,80:100" ;;
    *:forte) echo "45,50:60,60:80,70:90,78:100" ;;
    *:moderada) echo "35,55:50,65:70,75:85,82:100" ;;
    *:silenciosa) echo "20,60:35,70:55,78:75,84:100" ;;
  esac
}

volta_de_fabrica() { case "${2:-nbfc}:$1" in nbfc:silenciosa) echo 8 ;; *) echo "$PONTOS_VOLTA" ;; esac; }

piso_do_tipo() { case "${1:-nbfc}" in pwm) echo "$PWM_PISO" ;; *) echo "$NBFC_PISO" ;; esac; }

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
  if [ "${1:-nbfc}" = pwm ]; then echo $((M_LIMITE - PWM_FOLGA)); return; fi
  critica="$(sed -n ':a;$!{N;ba};s/.*"CriticalTemperature"[[:space:]]*:[[:space:]]*\([0-9]\{1,3\}\).*/\1/p' "$(nbfc_arquivo "$(nbfc_da_maquina)")" 2>/dev/null)"
  echo $(( ${critica:-$NBFC_CRITICA} - NBFC_FOLGA ))
}

pontos_da_curva() {
  local v tipo="${3:-nbfc}"
  P_PONTOS="$(pontos_de_fabrica "$1" "$tipo")"; P_VOLTA="$(volta_de_fabrica "$1" "$tipo")"; P_MOTIVO=""
  v="$(valor_da_chave "ENERGIA_PONTOS_${1^^}")"
  [ -n "$v" ] || return 0
  if v="$(validar_pontos "$v" "$(piso_do_tipo "$tipo")" "$2")"; then P_PONTOS="$v"; P_VOLTA="$PONTOS_VOLTA"; else P_MOTIVO="$v"; fi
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

vento_vivo() {
  local pid
  pid="$(ler "$VENTO_LACO")"
  case "$pid" in ''|*[!0-9]*) return 1 ;; esac
  grep -qzx ventoinha "/proc/$pid/cmdline" 2>/dev/null && grep -qz energia "/proc/$pid/cmdline" 2>/dev/null
}

curva_gravada() {
  local l=""
  read -r l 2>/dev/null <"$CURVA_ARQ"
  case "$l" in curva=forte) echo forte ;; curva=moderada) echo moderada ;; curva=silenciosa) echo silenciosa ;; *) echo original ;; esac
}

escolha_das_curvas() {
  local e
  e="$(curva_do_perfil desempenho),$(curva_do_perfil equilibrado),$(curva_do_perfil economia);$(valor_da_chave ENERGIA_PONTOS_FORTE);$(valor_da_chave ENERGIA_PONTOS_MODERADA);$(valor_da_chave ENERGIA_PONTOS_SILENCIOSA)"
  echo "${e//[!0-9a-z,:;]/_}"
}

recusa_vale() {
  local chave="" boot=""
  R_CODIGO=""; R_FRASE=""
  [ -f "$VENTO_RECUSA" ] || return 1
  { read -r chave; read -r R_CODIGO; read -r R_FRASE; } 2>/dev/null <"$VENTO_RECUSA"
  read -r boot 2>/dev/null <"$BOOT_ARQ"
  case "$R_CODIGO" in
    sinal) [ "$chave" = "mapa $M_FEITO" ] ;;
    tacometro|temperatura|mapa) [ "$chave" = "$boot $1" ] ;;
    *) return 1 ;;
  esac
}

recusa_escrever() {
  local boot="" chave i v
  read -r boot 2>/dev/null <"$BOOT_ARQ"
  chave="$boot $V_ESCOLHA"
  [ "$1" != sinal ] || chave="mapa $M_FEITO"
  mkdir -p "$VAR" 2>/dev/null
  {
    printf '%s\n%s\n%s\n' "$chave" "$1" "$2"
    if [ "$1" = sinal ]; then
      printf 'boot=%s\n' "$boot"
      for i in "${!M_CANAIS[@]}"; do
        [ "${M_PAPEL[$i]}" = ventoinha ] && [ "${M_MODO[$i]}" = 1 ] || continue
        v="${AB_SEGURO[$i]:-$PWM_MEIO}"
        [ "${3:-}" != meio ] || v=$PWM_MEIO
        printf 'canal=%s %s\n' "${M_CANAIS[$i]}" "$v"
      done
    fi
  } 2>/dev/null >"$VENTO_RECUSA.novo" && mv -f "$VENTO_RECUSA.novo" "$VENTO_RECUSA" 2>/dev/null
}

vento_por() {
  local tem=""
  read -r tem 2>/dev/null <"$1"
  [ "$tem" != "$2" ] || return 1
  [ "$VENTO_VER" = 1 ] || echo "$2" 2>/dev/null >"$1"
  return 0
}

vento_devolver() {
  local i b k v valor n=0 boot="" agora="" sinal=0 frase="ventoinha: de volta ao original da máquina"
  local -A seguro=()
  VENTO_VER="${1:-0}"
  [ "${2:-}" = memoria ] || mapa_ler canais || return 1
  if recusa_vale - && [ "$R_CODIGO" = sinal ]; then
    sinal=1; frase="ventoinha: canais no valor seguro, o mapa venceu"
    read -r agora 2>/dev/null <"$BOOT_ARQ"
    while IFS='=' read -r k v; do
      case "$k" in boot) boot="$v" ;; canal) seguro["${v%% *}"]="${v##* }" ;; esac
    done 2>/dev/null <"$VENTO_RECUSA"
    [ "$boot" = "$agora" ] || return 1
  fi
  for i in "${!M_CANAIS[@]}"; do
    [ "${M_PAPEL[$i]}" = ventoinha ] || continue
    b="$M_DIR/${M_CANAIS[$i]}"; valor="${M_VALOR[$i]}"
    if [ "${M_MODO[$i]}" != 1 ]; then
      if vento_por "${b}_enable" "${M_MODO[$i]}"; then n=$((n + 1)); fi
      continue
    fi
    if [ "$sinal" = 1 ]; then
      valor="${seguro[${M_CANAIS[$i]}]:-}"
      case "$valor" in ''|*[!0-9]*) continue ;; esac
    fi
    if vento_por "${b}_enable" 1; then n=$((n + 1)); fi
    if vento_por "$b" "$valor"; then n=$((n + 1)); fi
  done
  [ "$n" -gt 0 ] || return 1
  [ "$VENTO_VER" = 1 ] || mudou "$frase"
  return 0
}

vento_recusar() {
  recusa_escrever "$1" "$2" "${3:-}"
  printf 'curva=original\n' 2>/dev/null >"$CURVA_ARQ.novo" && mv -f "$CURVA_ARQ.novo" "$CURVA_ARQ" 2>/dev/null
  echo "energia: FALHOU ventoinha: $2" >&2
  vento_devolver
}

vento_sair() {
  vento_devolver
  rm -f "$VENTO_LACO" 2>/dev/null
  [ -z "$VENTO_DIZ" ] || rm -f "$PROVAS/ensaio" "$PROVAS/curva" "$PROVAS/recusa" 2>/dev/null
}

ventoinha() {
  local fd f x t ruim l1 l2 l3 antes=$'\n' ativo=0 nome="" N=0 nivel=0 baixo=0 teto=0 giro=0 i b v d en cur rpm taco par volta=0 ab=0 abn=0 frase="" dito
  local -a fontes=() pares=() PT=() PG=() C_GIRO=() C_QUIETO=() C_ESC=() C_ACK=() C_RPM=() C_DIR=() C_AVISO=()
  if [ "$(id -u)" != 0 ]; then
    echo "energia: ventoinha precisa de root (a unidade meowsystem-energia-ventoinha)" >&2
    return 1
  fi
  if ! qual_tipo; then
    case "$M_FALTA" in
      chip) falha "ventoinha: há mapa provado e o chip $M_CHIP não apareceu no kernel" ;;
      sensor) falha "ventoinha: há mapa provado e um sensor de temperatura dele não apareceu no kernel" ;;
      *) return 0 ;;
    esac
    return 1
  fi
  [ "$TIPO" = pwm ] || return 0
  fontes=("${M_FONTES[@]}"); V_ESCOLHA=""; AB_SEGURO=(); AB_OUTRO=(); AB_RPM=()
  echo "$$" 2>/dev/null >"$VENTO_LACO"
  trap vento_sair EXIT
  if [ -n "$VENTO_DIZ" ]; then trap 'exit 1' INT TERM HUP; else trap 'exit 0' INT TERM HUP; fi
  exec {fd}<> <(:)
  while :; do
    t=-1; ruim=0
    for f in "${fontes[@]}"; do
      x=""; read -r x 2>/dev/null <"$f"
      case "$x" in ''|*[!0-9]*) ruim=1 ;; *) x=$((10#$x / 1000)); [ "$x" -le "$t" ] || t=$x ;; esac
    done
    if [ ! -f "$MAPA" ] || [ "$MAPA" -nt "$VENTO_LACO" ]; then
      if [ "$ativo" = 1 ]; then ativo=0; vento_devolver 0 memoria; fi
      if [ -f "$MAPA" ]; then echo "$$" 2>/dev/null >"$VENTO_LACO"; antes=""; fi
    fi
    l1=""; l2=""; l3=""
    { read -r l1; read -r l2; read -r l3; } 2>/dev/null <"$CURVA_ARQ"
    if [ "$l1|$l2|$l3" != "$antes" ]; then
      antes="$l1|$l2|$l3"; ativo=0
      case "$l1" in
        curva=forte|curva=moderada|curva=silenciosa)
          if [ "$ab" = 0 ] && [[ "$l2" =~ ^pontos=[0-9]{1,3}(,[0-9]{1,3}:[0-9]{1,3}){1,6}$ ]] && mapa_ler; then
            fontes=("${M_FONTES[@]}"); nome="${l1#curva=}"; V_ESCOLHA="${l3#escolha=}"
            IFS=, read -r -a pares <<<"${l2#pontos=}"
            PT=(0); PG=("$((10#${pares[0]}))"); N=0
            for par in "${pares[@]:1}"; do N=$((N + 1)); PT[N]=$((10#${par%:*})); PG[N]=$((10#${par#*:})); done
            ativo=1; nivel=0; baixo=0; teto=0
            C_GIRO=(); C_QUIETO=(); C_ESC=(); C_ACK=(); C_RPM=(); C_DIR=(); C_AVISO=()
            echo "ventoinha: curva $nome"
          fi ;;
      esac
      [ "$ativo" = 1 ] || [ "$ab" != 0 ] || vento_devolver
    fi
    if [ "$ativo" = 1 ]; then
      x=""; read -r x 2>/dev/null <"$M_DIR/name"
      set -- "$M_DIR"/pwm[0-9]
      if [ "$x" != "$M_CHIP" ] || [ "$#" != "${#M_CANAIS[@]}" ] || [ ! -e "$1" ]; then
        ativo=0; vento_recusar mapa "o chip ou os canais não são mais os do mapa"
      elif [ "$ruim" = 1 ]; then
        ativo=0; vento_recusar temperatura "a leitura de temperatura veio vazia ou não é número"
      else
        if [ "$teto" = 1 ]; then
          if [ "$t" -le $((M_LIMITE - PWM_TETO - PWM_SOLTA)) ]; then
            teto=0; nivel=$N; baixo=0
            echo "ventoinha: de volta à curva $nome a $t °C"
          fi
        elif [ "$t" -ge $((M_LIMITE - PWM_TETO)) ]; then
          teto=1
          echo "ventoinha: 100% a $t °C, a $PWM_TETO °C do limite"
        fi
        giro=100
        if [ "$teto" = 0 ]; then
          while [ "$nivel" -lt "$N" ] && [ "$t" -ge "${PT[$((nivel + 1))]}" ]; do nivel=$((nivel + 1)); baixo=0; done
          if [ "$nivel" -gt 0 ] && [ "$t" -le $((PT[nivel] - PONTOS_VOLTA)) ]; then
            baixo=$((baixo + 1))
            if [ "$baixo" -gt "$PWM_ESPERA" ]; then nivel=$((nivel - 1)); baixo=0; fi
          else
            baixo=0
          fi
          giro=${PG[$nivel]}
          [ "$giro" -ge "$PWM_PISO" ] || giro=$PWM_PISO
          [ "$giro" -le 100 ] || giro=100
        fi
        for i in "${!M_CANAIS[@]}"; do
          [ "${M_PAPEL[$i]}" = ventoinha ] || continue
          b="$M_DIR/${M_CANAIS[$i]}"; taco="${M_TACO[$i]}"
          v=$(( (giro * 255 + 50) / 100 ))
          [ "${M_SINAL[$i]}" = normal ] || v=$((255 - v))
          rpm=0
          if [ "$taco" != - ]; then
            x=""; read -r x 2>/dev/null <"$M_DIR/$taco"
            case "$x" in ''|*[!0-9]*) ;; *) rpm=$((10#$x)) ;; esac
          fi
          en=""; cur=""
          read -r en 2>/dev/null <"${b}_enable"
          read -r cur 2>/dev/null <"$b"
          if [ "${C_GIRO[$i]:-}" != "$giro" ]; then
            C_DIR[i]=0
            if [ -n "${C_GIRO[$i]:-}" ] && [ "$taco" != - ] && [ "${C_QUIETO[$i]}" -ge "$PWM_ACOMODA" ]; then
              C_RPM[i]=$rpm
              if [ "$giro" -gt "${C_GIRO[$i]}" ]; then C_DIR[i]=1; else C_DIR[i]=-1; fi
            fi
            C_GIRO[i]=$giro; C_QUIETO[i]=0
          elif [ "$en" != 1 ] || { [ "$cur" != "$v" ] && [ "$cur" != "${C_ACK[$i]:-}" ]; }; then
            C_QUIETO[i]=0; C_DIR[i]=0
          else
            C_QUIETO[i]=$((C_QUIETO[i] + 1))
          fi
          [ "$en" = 1 ] || echo 1 2>/dev/null >"${b}_enable"
          if [ "$cur" != "$v" ] && { [ "${C_ESC[$i]:-}" != "$v" ] || [ "$cur" != "${C_ACK[$i]:-}" ]; }; then
            echo "$v" 2>/dev/null >"$b"
            x=""; read -r x 2>/dev/null <"$b"
            C_ESC[i]=$v; C_ACK[i]="$x"
            case "$x" in ''|*[!0-9]*) d=255 ;; *) d=$((10#$x - v)) ;; esac
            if [ "${d#-}" -gt 2 ] && [ -z "${C_AVISO[$i]:-}" ]; then
              C_AVISO[i]=1
              echo "energia: FALHOU ventoinha: o ${M_CANAIS[$i]} não aceitou $v (ficou em ${x:-nada})" >&2
            fi
          fi
          [ "$taco" != - ] && [ "${C_QUIETO[$i]}" -ge "$PWM_ACOMODA" ] || continue
          if [ "$rpm" -lt "$PWM_RPM" ]; then
            ativo=0; vento_recusar tacometro "o tacômetro ${taco%_input} leu $rpm RPM com o giro em $giro%"
            break
          fi
          d=${C_DIR[$i]}; C_DIR[i]=0
          if { [ "$d" = 1 ] && [ $((rpm * 100)) -le $((C_RPM[i] * 85)) ]; } || { [ "$d" = -1 ] && [ $((rpm * 100)) -ge $((C_RPM[i] * 115)) ]; }; then
            for x in "${!M_CANAIS[@]}"; do
              AB_SEGURO[x]=$PWM_MEIO; AB_OUTRO[x]=""; AB_RPM[x]=0
              [ "${M_TACO[$x]}" != - ] || continue
              v=${M_VALOR[$x]}; cur=$((255 - v))
              if { [ "${M_SINAL[$x]}" = normal ] && [ "$v" -gt "$cur" ]; } || { [ "${M_SINAL[$x]}" = invertido ] && [ "$v" -lt "$cur" ]; }; then
                AB_SEGURO[x]=$cur; AB_OUTRO[x]=$v
              else
                AB_SEGURO[x]=$v; AB_OUTRO[x]=$cur
              fi
            done
            ativo=0; ab=1; abn=0; frase="o giro de ${taco%_input} andou ao contrário do sinal do mapa"
            vento_recusar sinal "$frase" meio
            for x in "${!M_CANAIS[@]}"; do
              [ "${M_PAPEL[$x]}" = ventoinha ] && [ "${M_MODO[$x]}" = 1 ] && [ -n "${AB_OUTRO[$x]:-}" ] || continue
              echo "${AB_SEGURO[$x]}" 2>/dev/null >"$M_DIR/${M_CANAIS[$x]}"
            done
            break
          fi
        done
      fi
    elif [ "$ab" != 0 ]; then
      abn=$((abn + 1))
      if [ "$abn" -ge "$PWM_ACOMODA" ]; then
        abn=0
        for i in "${!M_CANAIS[@]}"; do
          [ "${M_PAPEL[$i]}" = ventoinha ] && [ "${M_MODO[$i]}" = 1 ] && [ "${M_TACO[$i]}" != - ] && [ -n "${AB_OUTRO[$i]:-}" ] || continue
          x=""; read -r x 2>/dev/null <"$M_DIR/${M_TACO[$i]}"
          case "$x" in ''|*[!0-9]*) x=0 ;; *) x=$((10#$x)) ;; esac
          if [ "$ab" = 1 ]; then
            AB_RPM[i]=$x
            echo "${AB_OUTRO[$i]}" 2>/dev/null >"$M_DIR/${M_CANAIS[$i]}"
          elif [ "$x" -gt "${AB_RPM[$i]}" ]; then
            v=${AB_SEGURO[$i]}; AB_SEGURO[i]=${AB_OUTRO[$i]}; AB_OUTRO[i]=$v
          fi
        done
        if [ "$ab" = 1 ]; then
          ab=2
        else
          ab=0
          recusa_escrever sinal "$frase"
          vento_devolver
        fi
      fi
    fi
    volta=$((volta + 1))
    if [ -n "$VENTO_DIZ" ]; then
      [ "$ativo" = 1 ] || [ "$ab" != 0 ] || break
      if [ "$ativo" = 1 ] && [ $((volta % VENTO_DIZ)) = 0 ]; then
        dito="ventoinha: $((volta / VENTO_DIZ)) min, $t °C, giro $giro%"
        for i in "${!M_CANAIS[@]}"; do
          [ "${M_PAPEL[$i]}" = ventoinha ] && [ "${M_TACO[$i]}" != - ] || continue
          x=""; read -r x 2>/dev/null <"$M_DIR/${M_TACO[$i]}"
          dito="$dito, ${M_TACO[$i]%_input} ${x:-?} RPM"
        done
        echo "$dito"
      fi
    fi
    [ -z "$VENTO_VOLTAS" ] || [ "$volta" -lt "$VENTO_VOLTAS" ] || { V_PASSOU=$ativo; break; }
    read -r -t "$VENTO_PAUSA" -u "$fd" _
  done
  return 0
}

aplicar_pwm() {
  local curva teto c escolha quer tem
  if ensaio_vivo; then return 0; fi
  curva="$(curva_do_perfil "$1")"
  teto="$(teto_dos_pontos pwm)"
  if [ "$SECO" = 0 ]; then
    for c in forte moderada silenciosa; do
      pontos_da_curva "$c" "$teto" pwm
      [ -z "$P_MOTIVO" ] || falha "ventoinha: ENERGIA_PONTOS_${c^^} recusada: $P_MOTIVO"
    done
  fi
  escolha="$(escolha_das_curvas)"
  if recusa_vale "$escolha"; then
    if [ "$SECO" = 0 ]; then
      case "$R_CODIGO" in
        sinal) falha "ventoinha: o mapa venceu, $R_FRASE; refaça-o com «meow ventoinhas criar»" ;;
        *) falha "ventoinha: curva recusada, $R_FRASE; vale até o próximo boot ou uma escolha nova no «meow ventoinhas»" ;;
      esac
    fi
    curva=original
  elif [ "$SECO" = 0 ] && [ -e "$VENTO_RECUSA" ]; then
    rm -f "$VENTO_RECUSA" 2>/dev/null
  fi
  if [ "$(curva_gravada)" != original ] && ! vento_vivo && vento_devolver 1; then
    if age; then vento_devolver; fi
  fi
  quer="curva=original"
  if [ "$curva" != original ]; then
    pontos_da_curva "$curva" "$teto" pwm
    quer="$(printf 'curva=%s\npontos=%s\nescolha=%s' "$curva" "$P_PONTOS" "$escolha")"
  fi
  tem="$(ler "$CURVA_ARQ")"
  [ "${tem:-curva=original}" != "$quer" ] || return 0
  age || return 0
  mkdir -p "$VAR" 2>/dev/null
  printf '%s\n' "$quer" 2>/dev/null >"$CURVA_ARQ.novo" && mv -f "$CURVA_ARQ.novo" "$CURVA_ARQ" 2>/dev/null || { falha "ventoinha: $CURVA_ARQ"; return; }
  mudou "ventoinha: curva $curva ($1)"
}

aplicar_ventoinha() {
  local curva base nome arq novo="" igual=1 teto c
  qual_tipo || return 0
  if [ "$TIPO" = pwm ]; then aplicar_pwm "$1"; return; fi
  curva="$(curva_do_perfil "$1")"
  base="$(nbfc_da_maquina)"
  nome="$base"
  teto="$(teto_dos_pontos)"
  if [ "$SECO" = 0 ]; then
    for c in forte moderada silenciosa; do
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
  local teto="$PONTOS_TETO" tipo=nbfc v
  case "${1:-}" in
    forte|moderada|silenciosa) ;;
    *) echo "energia: os pontos são da curva forte, da moderada ou da silenciosa" >&2; return 2 ;;
  esac
  if qual_tipo; then tipo="$TIPO"; teto="$(teto_dos_pontos "$TIPO")"; fi
  if [ "$#" -ge 2 ]; then
    v="$(validar_pontos "${2//[[:space:]]/}" "$(piso_do_tipo "$tipo")" "$teto")" || { echo "energia: pontos recusados: $v" >&2; return 1; }
    echo "$v"
    return 0
  fi
  pontos_da_curva "$1" "$teto" "$tipo"
  echo "$P_PONTOS"
  [ -z "$P_MOTIVO" ] || { echo "energia: ENERGIA_PONTOS_${1^^} recusada: $P_MOTIVO" >&2; return 1; }
}

devolver_ventoinha() {
  local base
  if [ "$(id -u)" != 0 ]; then
    echo "energia: ventoinha-original precisa de root" >&2
    return 1
  fi
  if ! nbfc_cuida; then vento_devolver; fi
  rm -f "$MAPA" "$CURVA_ARQ" "$VENTO_RECUSA" 2>/dev/null
  if [ "$(curva_no_ar)" != original ]; then
    base="$(nbfc_da_maquina)"
    if nbfc_cuida; then trocar_ventoinha "$base"; else nbfc config -s "$base" >/dev/null 2>&1; fi
    if [ "$(nbfc_escolhida)" = "$base" ]; then mudou "ventoinha: curva original da máquina"; else falha "ventoinha: a config $base não voltou"; return 1; fi
  fi
  rm -f "$NBFC_DERIVADAS"/*" (Meow forte).json" "$NBFC_DERIVADAS"/*" (Meow moderada).json" "$NBFC_DERIVADAS"/*" (Meow silenciosa).json"
}

achar_ventoinhas() {
  local h nome n f x cam melhor=0
  A_DIR=""; A_CHIP=""; A_CAMINHO=""; A_CLASSE=desktop; A_LIMITE=""
  A_CANAIS=(); A_TACOS=(); A_FONTES=(); A_LER=()
  x=""; read -r x 2>/dev/null <"$SYS/class/dmi/id/chassis_type"
  case "$x" in 8|9|10|11|14|30|31|32) A_CLASSE=notebook ;; esac
  for h in "$SYS"/class/hwmon/hwmon*; do
    nome=""; read -r nome 2>/dev/null <"$h/name"
    case "$nome" in ''|*[!A-Za-z0-9_-]*) continue ;; esac
    case "$PWM_ALHEIOS" in *" $nome "*) continue ;; esac
    n=0
    for f in "$h"/pwm[1-9]; do if [ -e "$f" ] && [ -e "${f}_enable" ]; then n=$((n + 1)); fi; done
    if [ "$n" -gt "$melhor" ] || { [ "$n" -gt 0 ] && [ "$n" = "$melhor" ] && [[ "$nome" < "$A_CHIP" ]]; }; then melhor=$n; A_DIR="$h"; A_CHIP="$nome"; fi
  done
  [ -n "$A_DIR" ] || return 1
  A_CAMINHO="$(caminho_do_hwmon "$A_DIR")" || return 1
  for f in "$A_DIR"/pwm[1-9]; do if [ -e "$f" ] && [ -e "${f}_enable" ]; then A_CANAIS+=("${f##*/}"); fi; done
  for f in "$A_DIR"/fan[1-9]_input; do [ ! -e "$f" ] || A_TACOS+=("${f##*/}"); done
  for h in "$SYS"/class/hwmon/hwmon*; do
    nome=""; read -r nome 2>/dev/null <"$h/name"
    case "$nome" in k10temp|zenpower|coretemp) ;; *) continue ;; esac
    [ -e "$h/temp1_input" ] && cam="$(caminho_do_hwmon "$h")" || continue
    A_FONTES+=("$nome $cam temp1_input"); A_LER+=("$h/temp1_input")
  done
  if [ "$A_CLASSE" = notebook ] || [ "${#A_FONTES[@]}" = 0 ]; then
    for f in "$A_DIR"/temp[1-9]_input; do
      x=""; read -r x 2>/dev/null <"$f"
      case "$x" in ''|*[!0-9]*) continue ;; esac
      [ "$x" -ge 15000 ] && [ "$x" -le 110000 ] || continue
      A_FONTES+=("$A_CHIP $A_CAMINHO ${f##*/}"); A_LER+=("$f")
    done
  fi
  for f in "${A_LER[@]}"; do
    x=""; read -r x 2>/dev/null <"${f%_input}_crit"
    case "$x" in ''|*[!0-9]*) continue ;; esac
    x=$((10#$x / 1000))
    [ "$x" -ge 60 ] && [ "$x" -le 115 ] || continue
    if [ -z "$A_LIMITE" ] || [ "$x" -lt "$A_LIMITE" ]; then A_LIMITE=$x; fi
  done
  [ -n "$A_LIMITE" ] || A_LIMITE="$PWM_LIMITE"
  return 0
}

achar_temperatura() {
  local f x
  A_TEMP=-1
  [ "${#A_LER[@]}" -gt 0 ] || return 1
  for f in "${A_LER[@]}"; do
    x=""; read -r x 2>/dev/null <"$f"
    case "$x" in ''|*[!0-9]*) return 1 ;; esac
    x=$((10#$x / 1000))
    [ "$x" -le "$A_TEMP" ] || A_TEMP=$x
  done
}

achar() {
  local i f x nbfc=nao mapa=nao
  if nbfc_cuida; then nbfc=sim; fi
  if ! achar_ventoinhas; then
    echo "classe=$A_CLASSE"; echo "nbfc=$nbfc"
    for f in "$SYS"/class/hwmon/hwmon*/fan[1-9]_input; do
      x=""; read -r x 2>/dev/null <"$f" || continue
      echo "taco=${f##*/} ${x:-?}"
    done
    return 3
  fi
  if mapa_ler; then mapa=sim; fi
  echo "classe=$A_CLASSE"; echo "nbfc=$nbfc"; echo "chip=$A_CHIP"; echo "caminho=$A_CAMINHO"; echo "limite=$A_LIMITE"
  for i in "${!A_FONTES[@]}"; do
    x=""; read -r x 2>/dev/null <"${A_LER[$i]}"
    case "$x" in ''|*[!0-9]*) x="?" ;; *) x=$((10#$x / 1000)) ;; esac
    f="${A_FONTES[$i]}"
    echo "fonte=${f%% *} ${f##* } $x"
  done
  for f in "${A_CANAIS[@]}"; do echo "canal=$f $(ler "$A_DIR/$f") $(ler "$A_DIR/${f}_enable")"; done
  for f in "${A_TACOS[@]}"; do echo "taco=$f $(ler "$A_DIR/$f")"; done
  echo "mapa=$mapa"
}

provas_dir() {
  mkdir -p "$PROVAS" 2>/dev/null
  [ -d "$PROVAS" ] && [ ! -L "$PROVAS" ]
}

ensaio_vivo() {
  local pid=""
  read -r pid 2>/dev/null <"$PROVAS/ensaio"
  case "$pid" in ''|*[!0-9]*) return 1 ;; esac
  grep -qzx ventoinha-ensaiar "/proc/$pid/cmdline" 2>/dev/null
}

curva_comandando() {
  if ensaio_vivo; then return 0; fi
  vento_vivo && [ "$(curva_gravada)" != original ]
}

prova_viva() {
  case "$1" in ''|*[!0-9]*) return 1 ;; esac
  grep -qzx ventoinha-provar "/proc/$1/cmdline" 2>/dev/null
}

prova_devolver_canal() {
  echo 1 2>/dev/null >"${1}_enable"
  echo "$2" 2>/dev/null >"$1"
  [ "$3" = 1 ] || echo "$3" 2>/dev/null >"${1}_enable"
}

prova_retomar() {
  local chip="" cam="" canal="" valor="" modo="" pid="" dir
  [ -e "$PROVAS/pendente" ] || [ -L "$PROVAS/pendente" ] || return 0
  if [ -f "$PROVAS/pendente" ] && [ ! -L "$PROVAS/pendente" ]; then
    read -r chip cam canal valor modo pid 2>/dev/null <"$PROVAS/pendente"
    if [ "$pid" != "$$" ] && prova_viva "$pid"; then return 1; fi
    case "$canal $valor $modo" in
      pwm[1-9]\ [0-9]\ [0-9]|pwm[1-9]\ [1-9][0-9]\ [0-9]|pwm[1-9]\ [12][0-9][0-9]\ [0-9])
        if [ "$valor" -le 255 ] && dir="$(hwmon_do_mapa "$chip" "$cam")" && [ -e "$dir/$canal" ]; then
          prova_devolver_canal "$dir/$canal" "$valor" "$modo"
          mudou "ventoinha: o $canal voltou ao valor de antes da prova que foi interrompida"
        fi ;;
    esac
  fi
  rm -f "$PROVAS/pendente" 2>/dev/null
  return 0
}

prova_sair() {
  [ -z "${P_BASE:-}" ] || prova_devolver_canal "$P_BASE" "$P_VALOR" "$P_MODO"
  P_BASE=""
  rm -f "$PROVAS/pendente" 2>/dev/null
}

tacos_ler() {
  local i x
  T_LIDOS=()
  for i in "${!A_TACOS[@]}"; do
    x=""; read -r x 2>/dev/null <"$A_DIR/${A_TACOS[$i]}"
    case "$x" in ''|*[!0-9]*) x=-1 ;; *) x=$((10#$x)) ;; esac
    T_LIDOS[i]=$x
  done
}

provar() {
  local canal="${1:-}" b valor="" modo="" ov="" om="" teste="" c d i x fd a p fez m maior=-1 taco="-" sinal="-" rumo=1 rpm=0 nota="" aceitou=1
  local -a antes=() depois=() passos=()
  if [ "$(id -u)" != 0 ]; then
    echo "energia: ventoinha-provar precisa de root (a ponte do MeowSystem, verbo ventoinha-provar)" >&2
    return 1
  fi
  case "$#:$canal" in 1:pwm[1-9]) ;; *) echo "energia: ventoinha-provar pede um canal, de pwm1 a pwm9" >&2; return 2 ;; esac
  provas_dir || { echo "energia: FALHOU ventoinha: não consegui criar $PROVAS" >&2; return 1; }
  prova_retomar || { echo "energia: outra prova de canal está em curso" >&2; return 1; }
  if nbfc_cuida; then echo "energia: aqui quem comanda as ventoinhas é o NBFC: não há canal a provar" >&2; return 1; fi
  achar_ventoinhas || { echo "energia: esta máquina não mostra canal pwm" >&2; return 3; }
  case " ${A_CANAIS[*]} " in *" $canal "*) ;; *) echo "energia: o chip $A_CHIP não tem o $canal" >&2; return 1 ;; esac
  if curva_comandando; then echo "energia: há curva no ar: a prova de canal pede as ventoinhas no original" >&2; return 1; fi
  achar_temperatura || { echo "energia: não consegui ler a temperatura: sem ela a prova não começa" >&2; return 1; }
  [ "$A_TEMP" -lt "$PROVA_QUENTE" ] || { echo "energia: a temperatura está em $A_TEMP °C: a prova pede menos de $PROVA_QUENTE °C" >&2; return 1; }
  b="$A_DIR/$canal"
  if mapa_ler canais && [ "$M_DIR" = "$A_DIR" ]; then
    if [ "$(curva_gravada)" != original ]; then
      vento_devolver
    elif recusa_vale - && [ "$R_CODIGO" = sinal ]; then
      for i in "${!M_CANAIS[@]}"; do
        if [ "${M_CANAIS[$i]}" = "$canal" ] && [ "${M_PAPEL[$i]}" = ventoinha ]; then ov="${M_VALOR[$i]}"; om="${M_MODO[$i]}"; fi
      done
    fi
  fi
  read -r valor 2>/dev/null <"$b"; read -r modo 2>/dev/null <"${b}_enable"
  case "$valor" in ''|*[!0-9]*|????*) valor="" ;; *) valor=$((10#$valor)) ;; esac
  case "$modo" in [0-9]) ;; *) modo="" ;; esac
  if [ -z "$valor" ] || [ -z "$modo" ] || [ "$valor" -gt 255 ]; then
    echo "energia: o $canal não deu valor e modo que se possam devolver" >&2
    return 1
  fi
  ov="${ov:-$valor}"; om="${om:-$modo}"
  if [ "$modo" = 1 ]; then
    for c in $PROVA_VALORES; do
      d=$((c - valor))
      if [ "${d#-}" -ge "$PROVA_PASSO" ]; then teste=$c; break; fi
    done
    [ "$teste" -gt "$valor" ] || rumo=-1
    passos=("$teste")
  else
    read -r -a passos <<< "$PROVA_PAR"
    teste="${PROVA_PAR// /,}"
  fi
  rm -f "$PROVAS/$canal" 2>/dev/null
  printf '%s %s %s %s %s %s\n' "$A_CHIP" "$A_CAMINHO" "$canal" "$valor" "$modo" "$$" 2>/dev/null >"$PROVAS/pendente.novo" && mv -f "$PROVAS/pendente.novo" "$PROVAS/pendente" 2>/dev/null \
    || { echo "energia: FALHOU ventoinha: não consegui guardar o valor de antes em $PROVAS" >&2; return 1; }
  P_BASE=""
  trap prova_sair EXIT
  trap 'exit 1' INT TERM HUP
  exec {fd}<> <(:)
  [ "$modo" != 1 ] || read -r -t "$PROVA_ASSENTA" -u "$fd" _
  tacos_ler; antes=("${T_LIDOS[@]}")
  P_BASE="$b"; P_VALOR=$valor; P_MODO=$modo
  [ "$modo" = 1 ] || echo 1 2>/dev/null >"${b}_enable"
  for c in "${passos[@]}"; do
    [ "${#depois[@]}" = 0 ] || antes=("${depois[@]}")
    echo "$c" 2>/dev/null >"$b"
    x=""; read -r x 2>/dev/null <"$b"
    case "$x" in ''|*[!0-9]*) aceitou=0 ;; *) d=$((10#$x - c)); [ "${d#-}" -le 2 ] || aceitou=0 ;; esac
    [ "$aceitou" = 1 ] || break
    read -r -t "$PROVA_ESPERA" -u "$fd" _
    tacos_ler; depois=("${T_LIDOS[@]}")
  done
  prova_sair
  trap - EXIT INT TERM HUP
  exec {fd}>&-
  echo "canal=$canal antes=$valor/$modo teste=$teste"
  if [ "$aceitou" = 0 ]; then
    echo "veredito=$canal - - recusou"
    return 0
  fi
  for i in "${!A_TACOS[@]}"; do
    a=${antes[$i]:--1}; p=${depois[$i]:--1}; m=0; fez=nada
    if [ "$a" -ge 0 ] && [ "$p" -ge 0 ]; then
      if [ "$a" -gt 0 ] && [ $((p * 100)) -le $((a * (100 - PROVA_MUDA))) ]; then m=-1; fez=caiu
      elif [ "$p" -gt "$a" ] && [ $((p * 100)) -ge $((a * (100 + PROVA_MUDA))) ]; then m=1; fez=subiu
      fi
    fi
    echo "taco=${A_TACOS[$i]} antes=$a depois=$p fez=$fez"
    [ "$m" != 0 ] || continue
    d=$((p - a)); d=${d#-}
    [ "$d" -gt "$maior" ] || continue
    maior=$d; taco="${A_TACOS[$i]}"; rpm=$a
    if [ "$m" = "$rumo" ]; then sinal=normal; else sinal=invertido; fi
  done
  if [ "$taco" = - ]; then
    if [ "$modo" = 1 ]; then nota=ouvir; else nota=surdo; rumo=0; fi
  elif [ "$om" = 1 ] && [ "$ov" = "$valor" ] && [ "$modo" = 1 ] && [ "$rpm" -lt "$PWM_RPM" ]; then
    nota=parado
  fi
  printf '%s %s %s %s %s %s %s %s\n' "$A_CHIP" "$A_CAMINHO" "$ov" "$om" "$rumo" "$taco" "$sinal" "${nota:--}" 2>/dev/null >"$PROVAS/$canal.novo" && mv -f "$PROVAS/$canal.novo" "$PROVAS/$canal" 2>/dev/null \
    || { echo "energia: FALHOU ventoinha: não consegui guardar a prova em $PROVAS" >&2; return 1; }
  echo "veredito=$canal $taco $sinal${nota:+ $nota}"
}

gravar() {
  local par canal rot chip cam ov om rumo taco sinal nota papel n=0 x feito linhas="" ouvido
  local -A rotulo=()
  if [ "$(id -u)" != 0 ]; then
    echo "energia: ventoinha-gravar precisa de root (a ponte do MeowSystem, verbo ventoinha-gravar)" >&2
    return 1
  fi
  [ "$#" -gt 0 ] || { echo "energia: ventoinha-gravar pede o rótulo de cada canal (pwmN=ventoinha|bomba|nada|baixou|subiu)" >&2; return 2; }
  for par in "$@"; do
    case "$par" in
      pwm[1-9]=ventoinha|pwm[1-9]=bomba|pwm[1-9]=nada|pwm[1-9]=baixou|pwm[1-9]=subiu) ;;
      *) echo "energia: rótulo fora da lista (pwmN=ventoinha|bomba|nada|baixou|subiu)" >&2; return 2 ;;
    esac
    canal="${par%%=*}"
    [ -z "${rotulo[$canal]:-}" ] || { echo "energia: o $canal veio duas vezes" >&2; return 2; }
    rotulo[$canal]="${par#*=}"
  done
  provas_dir || { echo "energia: FALHOU ventoinha: não consegui criar $PROVAS" >&2; return 1; }
  prova_retomar || { echo "energia: uma prova de canal está em curso" >&2; return 1; }
  if nbfc_cuida; then echo "energia: aqui quem comanda as ventoinhas é o NBFC: não há mapa a gravar" >&2; return 1; fi
  achar_ventoinhas || { echo "energia: esta máquina não mostra canal pwm" >&2; return 3; }
  [ "${#A_FONTES[@]}" -gt 0 ] || { echo "energia: não achei sensor de temperatura que sirva de fonte: sem ele não há curva, e o mapa não foi gravado" >&2; return 1; }
  for canal in "${!rotulo[@]}"; do
    case " ${A_CANAIS[*]} " in *" $canal "*) ;; *) echo "energia: o chip $A_CHIP não tem o $canal" >&2; return 1 ;; esac
  done
  for canal in "${A_CANAIS[@]}"; do
    rot="${rotulo[$canal]:-nada}"
    chip=""; cam=""; ov=""; om=""; rumo=""; taco=""; sinal=""; nota=""
    if [ -f "$PROVAS/$canal" ] && [ ! -L "$PROVAS/$canal" ]; then read -r chip cam ov om rumo taco sinal nota 2>/dev/null <"$PROVAS/$canal"; fi
    if [ "$chip" != "$A_CHIP" ] || [ "$cam" != "$A_CAMINHO" ]; then
      [ "$rot" = nada ] || { echo "energia: o $canal não tem prova nesta máquina: sem prova, o rótulo dele é nada" >&2; return 1; }
      ov=""; read -r ov 2>/dev/null <"$A_DIR/$canal"
      om=""; read -r om 2>/dev/null <"$A_DIR/${canal}_enable"
      taco=-; sinal=normal; papel=nao-provado
    else
      case "$rot" in
        bomba) papel=bomba ;;
        ventoinha)
          [ "$taco" != - ] || { echo "energia: o $canal não mostrou a rotação: o rótulo dele é baixou, subiu, bomba ou nada" >&2; return 1; }
          papel=ventoinha ;;
        baixou|subiu)
          papel=ventoinha
          if [ "$taco" = - ]; then
            case "$rumo" in 1|-1) ;; *) echo "energia: o $canal estava no automático e sem tacômetro que o acompanhe: não há como saber o sinal dele, e o rótulo é bomba ou nada" >&2; return 1 ;; esac
            ouvido=1; [ "$rot" = subiu ] || ouvido=-1
            if [ "$ouvido" = "$rumo" ]; then sinal=normal; else sinal=invertido; fi
          fi ;;
        *) papel=nao-provado ;;
      esac
      if [ "$nota" = parado ] && [ "$papel" = ventoinha ]; then papel=nao-provado; fi
      [ "$sinal" != - ] || sinal=normal
    fi
    [ "$papel" != ventoinha ] || n=$((n + 1))
    linhas="${linhas}canal=$canal $taco $sinal $papel $ov $om"$'\n'
  done
  [ "$n" -gt 0 ] || { echo "energia: nenhum canal ficou provado como ventoinha: o mapa não foi gravado e a máquina segue sem curva" >&2; return 1; }
  printf -v feito '%(%Y-%m-%dT%H:%M:%S)T' -1
  umask 022
  mkdir -p "$VAR" 2>/dev/null
  {
    printf 'versao=1\nfeito=%s.%s\nclasse=%s\nchip=%s\ncaminho=%s\nlimite=%s\n' "$feito" "$$" "$A_CLASSE" "$A_CHIP" "$A_CAMINHO" "$A_LIMITE"
    for x in "${A_FONTES[@]}"; do printf 'fonte=%s\n' "$x"; done
    printf '%s' "$linhas"
  } 2>/dev/null >"$MAPA.novo" || { echo "energia: FALHOU ventoinha: $MAPA" >&2; return 1; }
  if ! (MAPA="$MAPA.novo"; mapa_ler); then
    rm -f "$MAPA.novo" 2>/dev/null
    echo "energia: FALHOU ventoinha: o mapa montado não vale nesta máquina, e não foi gravado" >&2
    return 1
  fi
  if [ -L "$MAPA" ] || ! mv -f "$MAPA.novo" "$MAPA" 2>/dev/null; then
    rm -f "$MAPA.novo" 2>/dev/null
    echo "energia: FALHOU ventoinha: $MAPA" >&2
    return 1
  fi
  rm -f "$VENTO_RECUSA" "$PROVAS"/pwm[1-9] 2>/dev/null
  mudou "ventoinha: mapa gravado, $n de ${#A_CANAIS[@]} canais recebem curva"
  printf '%s' "$linhas"
}

esquecer() {
  local tinha=0 vencido=0
  if [ "$(id -u)" != 0 ]; then
    echo "energia: ventoinha-esquecer precisa de root (a ponte do MeowSystem, verbo ventoinha-esquecer)" >&2
    return 1
  fi
  if provas_dir; then
    prova_retomar || { echo "energia: uma prova de canal está em curso" >&2; return 1; }
  fi
  if ensaio_vivo; then echo "energia: a prova de dez minutos está em curso" >&2; return 1; fi
  if [ -e "$MAPA" ] || [ -L "$MAPA" ]; then tinha=1; fi
  if ! nbfc_cuida && mapa_ler canais; then
    if recusa_vale - && [ "$R_CODIGO" = sinal ]; then vencido=1; fi
    rm -f "$MAPA" "$CURVA_ARQ" 2>/dev/null
    vento_devolver 0 memoria
  fi
  rm -f "$MAPA" "$CURVA_ARQ" "$VENTO_RECUSA" "$PROVAS"/pwm[1-9] 2>/dev/null
  if [ "$tinha" = 1 ] && [ "$vencido" = 1 ]; then
    mudou "ventoinha: mapa esquecido; o sinal dele tinha vencido, e os canais ficam como estão, sem voltar ao valor de antes do Meow"
  elif [ "$tinha" = 1 ]; then
    mudou "ventoinha: mapa esquecido, as ventoinhas ficam no original da máquina"
  fi
  return 0
}

ensaiar() {
  local curva="${1:-}" v escolha fd
  if [ "$(id -u)" != 0 ]; then
    echo "energia: ventoinha-ensaiar precisa de root (a ponte do MeowSystem, verbo ventoinha-ensaiar)" >&2
    return 1
  fi
  case "$#:$curva" in 2:forte|2:moderada|2:silenciosa) ;; *) echo "energia: ventoinha-ensaiar pede a curva (forte, moderada ou silenciosa) e os pontos dela" >&2; return 2 ;; esac
  provas_dir || { echo "energia: FALHOU ventoinha: não consegui criar $PROVAS" >&2; return 1; }
  prova_retomar || { echo "energia: uma prova de canal está em curso" >&2; return 1; }
  if ensaio_vivo; then echo "energia: outra prova de dez minutos está em curso" >&2; return 1; fi
  qual_tipo && [ "$TIPO" = pwm ] || { echo "energia: não há mapa provado nesta máquina: a prova da curva vem depois do mapa" >&2; return 1; }
  v="$(validar_pontos "$2" "$PWM_PISO" "$(teto_dos_pontos pwm)")" || { echo "energia: pontos recusados: $v" >&2; return 1; }
  echo "$$" 2>/dev/null >"$PROVAS/ensaio" || { echo "energia: FALHOU ventoinha: $PROVAS/ensaio" >&2; return 1; }
  if [ "$(curva_gravada)" != original ]; then
    printf 'curva=original\n' 2>/dev/null >"$CURVA_ARQ.novo" && mv -f "$CURVA_ARQ.novo" "$CURVA_ARQ" 2>/dev/null
    if vento_vivo; then
      exec {fd}<> <(:)
      read -r -t "$VENTO_PAUSA" -u "$fd" _
      read -r -t 1 -u "$fd" _
      exec {fd}>&-
    else
      vento_devolver
    fi
  fi
  escolha="$(escolha_das_curvas)"
  CURVA_ARQ="$PROVAS/curva"; VENTO_LACO="$PROVAS/laco"; VENTO_RECUSA="$PROVAS/recusa"
  VENTO_VOLTAS="$ENSAIO_VOLTAS"; VENTO_DIZ="$ENSAIO_DIZ"; V_PASSOU=0
  rm -f "$VENTO_RECUSA" 2>/dev/null
  printf 'curva=%s\npontos=%s\nescolha=%s\n' "$curva" "$v" "$escolha" 2>/dev/null >"$CURVA_ARQ" || { rm -f "$PROVAS/ensaio" 2>/dev/null; echo "energia: FALHOU ventoinha: $CURVA_ARQ" >&2; return 1; }
  ventoinha
  if [ "$V_PASSOU" = 1 ]; then
    echo "ventoinha: a curva $curva ficou $((ENSAIO_VOLTAS / ENSAIO_DIZ)) min no ar sem nenhuma rede disparar"
    return 0
  fi
  echo "energia: FALHOU ventoinha: a prova da curva $curva não chegou ao fim" >&2
  return 1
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

  if qual_tipo; then
    if [ "$TIPO" = nbfc ]; then echo "ventoinha=$(curva_no_ar)"
    elif vento_vivo; then echo "ventoinha=$(curva_gravada)"
    else echo "ventoinha=original"
    fi
    for perfil in desempenho equilibrado economia; do echo "ventoinha_$perfil=$(curva_do_perfil "$perfil")"; done
    teto="$(teto_dos_pontos "$TIPO")"
    for curva in forte moderada silenciosa; do pontos_da_curva "$curva" "$teto" "$TIPO"; echo "curva_$curva=$P_PONTOS"; done
    echo "controle_ventoinha=$TIPO"
    if [ "$TIPO" = pwm ] && recusa_vale "$(escolha_das_curvas)"; then echo "controle_ventoinha_recusa=$R_CODIGO"; fi
  elif [ -n "$M_FALTA" ]; then
    echo "controle_ventoinha_falta=$M_FALTA"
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
  ventoinha) ventoinha; exit $? ;;
  ventoinha-aqui) qual_tipo && [ "$TIPO" = pwm ]; exit $? ;;
  ventoinha-devolver)
    if [ "$(id -u)" != 0 ]; then echo "energia: ventoinha-devolver precisa de root" >&2; exit 1; fi
    if ! nbfc_cuida; then vento_devolver; fi
    if ! vento_vivo; then rm -f "$VENTO_LACO" 2>/dev/null; fi ;;
  ventoinha-achar) achar; exit $? ;;
  ventoinha-provar) shift; provar "$@"; exit $? ;;
  ventoinha-gravar) shift; gravar "$@"; exit $? ;;
  ventoinha-esquecer) esquecer; exit $? ;;
  ventoinha-ensaiar) shift; ensaiar "$@"; exit $? ;;
  acer-pwm) acer_pwm ;;
  pontos) shift; pontos "$@"; exit $? ;;
  turbo) turbo; exit $? ;;
  turbo-aqui) turbo_aqui; exit $? ;;
  turbo-devolver)
    if [ "$(id -u)" != 0 ]; then echo "energia: turbo-devolver precisa de root" >&2; exit 1; fi
    if turbo_aqui; then turbo_devolver; fi ;;
  *) echo "uso: energia.sh estado|aplicar|vigiar|versão|trava|ventoinha-original|ventoinha|ventoinha-aqui|ventoinha-devolver|ventoinha-achar|ventoinha-provar <pwmN>|ventoinha-gravar <pwmN=rótulo>…|ventoinha-esquecer|ventoinha-ensaiar <curva> <pontos>|acer-pwm|pontos <curva> [<pontos>]|turbo|turbo-aqui|turbo-devolver" >&2; exit 2 ;;
esac
