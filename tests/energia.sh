#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
ENERGIA="${ENERGIA:-$RAIZ/scripts/energia.sh}"
PONTE_FONTE="${PONTE_FONTE:-$RAIZ/scripts/ponte_root.sh}"
ETAPA="${ETAPA:-$RAIZ/scripts/energia_etapa.sh}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
falhas=0
ok()    { printf '  ok    %s\n' "$1"; }
falha() { printf '  FALHA %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/        /'; falhas=$((falhas + 1)); }
confere() { if (set +o pipefail; eval "$2"); then ok "$1"; else falha "$1" "${3:-}"; fi; }
igual() { if [ "$2" = "$3" ]; then ok "$1"; else falha "$1" "veio:     $(printf '%s' "$2" | tr '\n' '|')
esperado: $(printf '%s' "$3" | tr '\n' '|')"; fi; }

FALSOS="$T/falsos"; mkdir -p "$FALSOS"
cat > "$FALSOS/id" <<'FIM'
#!/bin/bash
echo "${FALSO_UID:-0}"
FIM
cat > "$FALSOS/logger" <<'FIM'
#!/bin/bash
echo "logger $*" >> "$FALSO/chamadas.log"
FIM
cat > "$FALSOS/iwconfig" <<'FIM'
#!/bin/bash
echo "iwconfig $*" >> "$FALSO/chamadas.log"
if [ "${2:-}" = power ]; then
  [ -e "$FALSO/teimoso" ] || echo off > "$FALSO/wifi.$1"
  exit 0
fi
printf '%s  IEEE 802.11  ESSID:"x"\n          Power Management:%s\n' "$1" "$(cat "$FALSO/wifi.$1")"
FIM
cat > "$FALSOS/iw" <<'FIM'
#!/bin/bash
echo "iw $*" >> "$FALSO/chamadas.log"
if [ "${3:-}" = set ]; then
  [ -e "$FALSO/teimoso" ] || echo off > "$FALSO/wifi.$2"
  exit 0
fi
echo "Power save: $(cat "$FALSO/wifi.$2")"
FIM
cat > "$FALSOS/ethtool" <<'FIM'
#!/bin/bash
echo "ethtool $*" >> "$FALSO/chamadas.log"
if [ "$1" = --show-eee ]; then
  if [ ! -e "$FALSO/eee.$2" ]; then echo "netlink error: Operation not supported" >&2; exit 95; fi
  printf 'EEE settings for %s:\n\tEEE status: %s\n' "$2" "$(cat "$FALSO/eee.$2")"
  exit 0
fi
if [ "$1" = --set-eee ]; then
  [ -e "$FALSO/teimoso" ] || echo disabled > "$FALSO/eee.$2"
  exit 0
fi
FIM
cat > "$FALSOS/systemctl" <<'FIM'
#!/bin/bash
echo "systemctl $*" >> "$FALSO/chamadas.log"
case "$1" in
  cat) [ -e "$FALSO/powerd-existe" ] ;;
  is-enabled) [ -e "$FALSO/powerd-habilitado" ] ;;
  is-active) [ -e "$FALSO/powerd-ativo" ] ;;
  enable) : > "$FALSO/powerd-habilitado" ;;
  start) : > "$FALSO/powerd-ativo" ;;
esac
FIM
cat > "$FALSOS/nmcli" <<'FIM'
#!/bin/bash
echo "nmcli $*" >> "$FALSO/chamadas.log"
FIM
cat > "$FALSOS/NetworkManager" <<'FIM'
#!/bin/bash
echo "NetworkManager $*" >> "$FALSO/chamadas.log"
FIM
cat > "$FALSOS/nvidia-smi" <<'FIM'
#!/bin/bash
echo "92.75, 95.00"
FIM
chmod +x "$FALSOS"/*

nova() {
  local d="$T/$1" u
  mkdir -p "$d/nm/etc/NetworkManager/conf.d" "$d/sys/class/net/lo" "$d/sys/class/net/docker0" "$d/sys/class/power_supply" "$d/bin" "$d/falso"
  echo 1 > "$d/sys/class/net/docker0/type"
  for u in cat grep sed awk head dirname find sort rm; do ln -s "$(command -v "$u")" "$d/bin/$u"; done
  : > "$d/falso/chamadas.log"
  echo "$d"
}
com() { local d="$1" c; shift; for c in "$@"; do cp "$FALSOS/$c" "$d/bin/$c"; done; }
tomada() {
  mkdir -p "$1/sys/class/power_supply/ACAD"
  echo Mains > "$1/sys/class/power_supply/ACAD/type"
  echo "${2:-1}" > "$1/sys/class/power_supply/ACAD/online"
}
bateria() {
  local d="$1/sys/class/power_supply/BAT1"
  mkdir -p "$d"
  echo Battery > "$d/type"
  echo "$2" > "$d/capacity"
  echo "$3" > "$d/status"
}
com_acer() {
  mkdir -p "$1/sys/bus/wmi/drivers/acer-wmi-battery"
  echo "$2" > "$1/sys/bus/wmi/drivers/acer-wmi-battery/health_mode"
}
com_kernel() {
  local d="$1/sys/class/power_supply/BAT1"
  echo "$2" > "$d/charge_control_end_threshold"
  [ -z "${3:-}" ] || echo "$3" > "$d/charge_control_start_threshold"
  return 0
}
wifi() {
  mkdir -p "$1/sys/class/net/$2/wireless"
  echo 1 > "$1/sys/class/net/$2/type"
  echo "$3" > "$1/sys/class/net/$2/operstate"
  echo "${4:-on}" > "$1/falso/wifi.$2"
}
cabo() {
  mkdir -p "$1/sys/class/net/$2/device"
  echo 1 > "$1/sys/class/net/$2/type"
  echo "$3" > "$1/sys/class/net/$2/carrier"
  echo "$4" > "$1/sys/class/net/$2/speed"
  [ -z "${5:-}" ] || echo "$5" > "$1/falso/eee.$2"
  return 0
}
powerd() {
  : > "$1/falso/powerd-existe"
  [ -z "${2:-}" ] || : > "$1/falso/powerd-habilitado"
  [ -z "${3:-}" ] || : > "$1/falso/powerd-ativo"
  return 0
}
nmconf() { mkdir -p "$(dirname "$1/nm/$2")"; printf '%s\n' "${@:3}" > "$1/nm/$2"; }
nmcaminho() { echo "$1/nm/etc/NetworkManager/conf.d/zz-meowsystem-wifi-powersave.conf"; }
nmantigo() { echo "$1/nm/etc/NetworkManager/conf.d/99-meowsystem-wifi.conf"; }
conf() { printf '%s\n' "${@:2}" > "$1/meow.conf"; }
roda() {
  local d="$1"; shift
  env -i PATH="$d/bin" FALSO="$d/falso" FALSO_UID="${FALSO_UID:-0}" MEOW_ENERGIA_SYS="$d/sys" \
      MEOW_ENERGIA_NM_RAIZ="$d/nm" MEOW_ENERGIA_CONF="$d/meow.conf" \
      MEOW_ENERGIA_REARME="$d/falso/rearme" "$BASH" "$ENERGIA" "$@"
}
chamadas() { cat "$1/falso/chamadas.log"; }
escritas() { grep -cE 'systemctl (enable|start)|set-eee|set power_save|power off|reload conf|logger' "$1/falso/chamadas.log"; }

printf '\n1. estado: o contrato do 0.3.0 e o valor novo, por máquina\n'
d="$(nova acer)"; com "$d" id iwconfig ethtool systemctl nmcli nvidia-smi
tomada "$d" 1; bateria "$d" 80 "Not charging"; com_acer "$d" 1
wifi "$d" wlan0 up on; cabo "$d" eno1 1 1000 "enabled - active"; powerd "$d" 1 1
roda "$d" estado > "$T/estado.txt" 2>&1; rc=$?
igual "Acer com acer-wmi-battery: trava80, Wi-Fi on, cabo com EEE, powerd ligado" "$rc $(cat "$T/estado.txt")" "0 bateria=trava80
bateria_carga=80
bateria_status=Not charging
wifi=on
wifi_placa=wlan0
cabo=1000
cabo_eee=on
gpu_boost=on
gpu_limite=92.75/95 W"
echo 0 > "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode"
igual "health_mode 0 é bateria=livre" "$(roda "$d" estado | sed -n 1p)" "bateria=livre"
rm "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode"
igual "bateria sem trava nenhuma é bateria=sem-suporte" "$(roda "$d" estado | sed -n 1p)" "bateria=sem-suporte"

d="$(nova notebook)"; com "$d" id
tomada "$d" 1; bateria "$d" 80 "Not charging"; com_kernel "$d" 80 75
igual "notebook com o padrão do kernel no alvo: trava80" "$(roda "$d" estado | sed -n 1p)" "bateria=trava80"
com_kernel "$d" 100
igual "kernel em 100: livre" "$(roda "$d" estado | sed -n 1p)" "bateria=livre"
com_kernel "$d" 60
igual "kernel em 60 com alvo 80: livre (não é o que a conf pede)" "$(roda "$d" estado | sed -n 1p)" "bateria=livre"
conf "$d" 'ENERGIA_TRAVA="nao"'
igual "com ENERGIA_TRAVA=nao, o 60 que ela pôs conta como trava ligada" "$(roda "$d" estado | sed -n 1p)" "bateria=trava80"

d="$(nova desktop)"; com "$d" id iwconfig ethtool systemctl nmcli nvidia-smi
wifi "$d" wlx1 up off; cabo "$d" enp8s0 0 -1; powerd "$d" "" 1
igual "desktop sem bateria: nada de bateria nem gpu; Wi-Fi off; cabo desligado sem EEE" "$(roda "$d" estado)" "wifi=off
wifi_placa=wlx1
cabo=desligado
cabo_eee=sem-suporte"

d="$(nova mouse)"; com "$d" id
mkdir -p "$d/sys/class/power_supply/hidpp"; echo Battery > "$d/sys/class/power_supply/hidpp/type"; echo Device > "$d/sys/class/power_supply/hidpp/scope"; echo 50 > "$d/sys/class/power_supply/hidpp/capacity"
igual "a bateria do mouse (scope Device) não conta como bateria da máquina" "$(roda "$d" estado)" ""

d="$(nova vazio)"
igual "máquina sem nada: estado sai 0 e não diz nada" "$(roda "$d" estado 2>&1; echo "rc=$?")" "rc=0"

printf '\n2. a trava furada\n'
d="$(nova furada-acer)"; com "$d" id
tomada "$d" 1; bateria "$d" 95 Charging; com_acer "$d" 1
igual "Acer: na tomada, carregando a 95% com a trava lida como ligada, é furada" "$(roda "$d" estado | sed -n 1p)" "bateria=furada"
bateria "$d" 81 Charging
igual "81% carregando ainda é trava80 (o alvo + 1 é folga)" "$(roda "$d" estado | sed -n 1p)" "bateria=trava80"
bateria "$d" 95 "Not charging"
igual "acima do alvo e sem carregar é trava80 (descarregando devagar)" "$(roda "$d" estado | sed -n 1p)" "bateria=trava80"
bateria "$d" 95 Charging; tomada "$d" 0
igual "carregando sem tomada ligada não é furada" "$(roda "$d" estado | sed -n 1p)" "bateria=trava80"
tomada "$d" 1; com_acer "$d" 0
igual "com a trava desligada, carregar a 95% é livre, não furada" "$(roda "$d" estado | sed -n 1p)" "bateria=livre"
d="$(nova furada-kernel)"; com "$d" id
tomada "$d" 1; bateria "$d" 92 Charging; com_kernel "$d" 85
igual "kernel: carregando a 92% com o limite em 85, mesmo sem ser o alvo, a leitura manda: livre" "$(roda "$d" estado | sed -n 1p)" "bateria=livre"
com_kernel "$d" 80
igual "kernel: carregando a 92% com o limite em 80 é furada" "$(roda "$d" estado | sed -n 1p)" "bateria=furada"
echo 1500000 > "$d/sys/class/power_supply/BAT1/current_now"
igual "«Charging» com corrente entrando é furada" "$(roda "$d" estado | sed -n 1p)" "bateria=furada"
echo 0 > "$d/sys/class/power_supply/BAT1/current_now"
igual "«Charging» com corrente 0 (o firmware só não trocou o status) não é furada" "$(roda "$d" estado | sed -n 1p)" "bateria=trava80"
rm "$d/sys/class/power_supply/BAT1/current_now"; echo 0 > "$d/sys/class/power_supply/BAT1/power_now"
igual "sem current_now, a potência 0 também segura a furada" "$(roda "$d" estado | sed -n 1p)" "bateria=trava80"
rm "$d/sys/class/power_supply/BAT1/power_now"

printf '\n3. aplicar\n'
d="$(nova ap-acer)"; com "$d" id iwconfig ethtool systemctl nmcli nvidia-smi logger NetworkManager
tomada "$d" 1; bateria "$d" 80 "Not charging"; com_acer "$d" 0
wifi "$d" wlan0 up on; cabo "$d" eno1 1 1000 "enabled - active"; powerd "$d" "" ""
nmconf "$d" usr/lib/NetworkManager/conf.d/default-wifi-powersave-on.conf '[connection]' 'wifi.powersave = 3'
roda "$d" aplicar > "$T/a1.txt" 2>&1; rc1=$?
igual "Acer sujo: uma linha por mudança, rc 0" "$rc1 $(cat "$T/a1.txt")" "0 bateria: trava de 80% ligada
gpu: nvidia-powerd habilitado
gpu: nvidia-powerd ligado
wifi: wifi.powersave=2 em zz-meowsystem-wifi-powersave.conf
wifi: economia desligada em wlan0
cabo: EEE desligado em eno1"
igual "o estado depois do aplicar é o desejado" "$(roda "$d" estado | tr '\n' ' ')" \
  "bateria=trava80 bateria_carga=80 bateria_status=Not charging wifi=off wifi_placa=wlan0 cabo=1000 cabo_eee=off gpu_boost=on gpu_limite=92.75/95 W "
igual "o drop-in do NetworkManager tem a seção própria do Meow com wifi.powersave=2 e o conf foi recarregado" \
  "$(cat "$(nmcaminho "$d")" | tr '\n' '|') $(grep -c 'nmcli general reload conf' "$d/falso/chamadas.log")" "[connection.meowsystem-wifi-powersave]|match-device=type:wifi|wifi.powersave=2| 1"
igual "cada mudança foi para o journal" "$(grep -c '^logger -t meowsystem-energia' "$d/falso/chamadas.log")" "6"
: > "$d/falso/chamadas.log"
roda "$d" aplicar > "$T/a2.txt" 2>&1; rc2=$?
igual "a 2ª passada não imprime nada, sai 0 e não chama nenhum comando que escreve" "$rc2 [$(cat "$T/a2.txt")] $(escritas "$d")" "0 [] 0"

d="$(nova ap-kernel)"; com "$d" id
tomada "$d" 0; bateria "$d" 60 Discharging; com_kernel "$d" 100 96
roda "$d" aplicar > "$T/a1.txt" 2>&1; rc1=$?
igual "kernel: baixa o início (que estava acima do alvo) e põe o fim no alvo" \
  "$rc1 $(cat "$T/a1.txt") $(cat "$d/sys/class/power_supply/BAT1/charge_control_end_threshold") $(cat "$d/sys/class/power_supply/BAT1/charge_control_start_threshold")" \
  "0 bateria: trava de 80% ligada 80 75"
roda "$d" aplicar > "$T/a2.txt" 2>&1
igual "kernel: a 2ª passada é vazia" "[$(cat "$T/a2.txt")]" "[]"
rm "$d/sys/class/power_supply/BAT1/charge_control_start_threshold"; com_kernel "$d" 100
roda "$d" aplicar > /dev/null 2>&1
igual "kernel sem charge_control_start_threshold: só o fim, sem criar o início" \
  "$(cat "$d/sys/class/power_supply/BAT1/charge_control_end_threshold") $([ -e "$d/sys/class/power_supply/BAT1/charge_control_start_threshold" ] && echo criou || echo nao)" "80 nao"
conf "$d" 'ENERGIA_TRAVA="90"'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "ENERGIA_TRAVA=90 leva o fim a 90" "$(cat "$T/a.txt") $(cat "$d/sys/class/power_supply/BAT1/charge_control_end_threshold")" "bateria: trava de 90% ligada 90"
for ruim in 30 101 abc ""; do
  conf "$d" "ENERGIA_TRAVA=\"$ruim\""
  roda "$d" aplicar > /dev/null 2>&1
  igual "ENERGIA_TRAVA=\"$ruim\" não vale: cai no 80" "$(cat "$d/sys/class/power_supply/BAT1/charge_control_end_threshold")" "80"
done
conf "$d" 'ENERGIA_TRAVA="100"'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "ENERGIA_TRAVA=100 solta a carga" "$(cat "$T/a.txt") $(cat "$d/sys/class/power_supply/BAT1/charge_control_end_threshold")" "bateria: trava desligada 100"

d="$(nova ap-acer-90)"; com "$d" id
tomada "$d" 0; bateria "$d" 60 Discharging; com_acer "$d" 0; conf "$d" 'ENERGIA_TRAVA="90"'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "Acer só tem 80: com 90 pedido, nada se escreve e o estado diz sem-suporte" "[$(cat "$T/a.txt")] $(cat "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode") $(roda "$d" estado | sed -n 1p)" "[] 0 bateria=sem-suporte"

d="$(nova rearme-acer)"; com "$d" id logger
tomada "$d" 1; bateria "$d" 95 Charging; com_acer "$d" 1
touch -d '2000-01-01' "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode"
roda "$d" aplicar > "$T/a.txt" 2>&1; rc=$?
igual "Acer furada: aplicar rearma e diz" "$rc $(cat "$T/a.txt") $(cat "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode")" "0 bateria: trava de 80% furada, rearmada 1"
confere "o health_mode foi escrito de novo, mesmo lendo 1" '[ "$(stat -c %Y "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode")" -gt 1000000000 ]'
d="$(nova rearme-kernel)"; com "$d" id logger
tomada "$d" 1; bateria "$d" 95 Charging; com_kernel "$d" 80 75
touch -d '2000-01-01' "$d/sys/class/power_supply/BAT1/charge_control_end_threshold"
roda "$d" aplicar > "$T/a.txt" 2>&1; rc=$?
igual "kernel furada: aplicar rearma e o fim volta ao alvo" "$rc $(cat "$T/a.txt") $(cat "$d/sys/class/power_supply/BAT1/charge_control_end_threshold")" "0 bateria: trava de 80% furada, rearmada 80"
confere "o fim foi escrito de novo, mesmo lendo o alvo" '[ "$(stat -c %Y "$d/sys/class/power_supply/BAT1/charge_control_end_threshold")" -gt 1000000000 ]'
touch -d '2000-01-01' "$d/sys/class/power_supply/BAT1/charge_control_end_threshold"
roda "$d" aplicar > "$T/a.txt" 2>&1; rc=$?
confere "logo depois de rearmar, segue «Charging» (o udev manda vários eventos na ligação): não rearma de novo, não diz nada" \
  '[ "$rc" = 0 ] && [ ! -s "$T/a.txt" ] && [ "$(stat -c %Y "$d/sys/class/power_supply/BAT1/charge_control_end_threshold")" -lt 1000000000 ]' "$(cat "$T/a.txt")"
touch -d '-6 min' "$d/falso/rearme"
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "passados 5 minutos, se ainda fura, rearma outra vez" "$(cat "$T/a.txt")" "bateria: trava de 80% furada, rearmada"
d="$(nova rearme-corrente-zero)"; com "$d" id logger
tomada "$d" 1; bateria "$d" 95 Charging; com_acer "$d" 1; echo 0 > "$d/sys/class/power_supply/BAT1/current_now"
touch -d '2000-01-01' "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode"
roda "$d" aplicar > "$T/a.txt" 2>&1
confere "acima de 80% na tomada, «Charging» com corrente 0: o aplicar não rearma" \
  '[ ! -s "$T/a.txt" ] && [ "$(stat -c %Y "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode")" -lt 1000000000 ]' "$(cat "$T/a.txt")"
d="$(nova sem-furada)"; com "$d" id
tomada "$d" 1; bateria "$d" 80 "Not charging"; com_acer "$d" 1
touch -d '2000-01-01' "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode"
roda "$d" aplicar > "$T/a.txt" 2>&1
confere "trava boa não é reescrita (idempotente)" '[ ! -s "$T/a.txt" ] && [ "$(stat -c %Y "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode")" -lt 1000000000 ]'

d="$(nova sem-suporte)"; com "$d" id
tomada "$d" 1; bateria "$d" 95 Charging
igual "bateria sem trava: aplicar não diz nada da bateria" "[$(roda "$d" aplicar 2>&1)]" "[]"

d="$(nova ap-desktop)"; com "$d" id iwconfig ethtool systemctl nmcli nvidia-smi NetworkManager
wifi "$d" wlx1 up on; cabo "$d" enp8s0 1 1000 "enabled"; powerd "$d" "" ""
nmconf "$d" etc/NetworkManager/conf.d/x.conf '[connection]' 'wifi.powersave=2'
roda "$d" aplicar > "$T/a.txt" 2>&1; rc=$?
igual "desktop: o nvidia-powerd nunca é tocado (nem enable, nem start, nem consulta)" \
  "$rc $(grep -c systemctl "$d/falso/chamadas.log") $([ -e "$d/falso/powerd-habilitado" ] || [ -e "$d/falso/powerd-ativo" ] && echo tocado || echo intacto)" "0 0 intacto"
igual "desktop: o Wi-Fi e o cabo seguem sendo ajustados" "$(grep -c 'wifi: economia desligada\|cabo: EEE desligado' "$T/a.txt")" "2"

printf '\n4. as quatro chaves\n'
suja() {
  local d; d="$(nova "$1")"; com "$d" id iwconfig ethtool systemctl nmcli nvidia-smi NetworkManager
  tomada "$d" 1; bateria "$d" 80 "Not charging"; com_acer "$d" 0
  wifi "$d" wlan0 up on; cabo "$d" eno1 1 1000 "enabled"; powerd "$d" "" ""
  nmconf "$d" etc/NetworkManager/conf.d/x.conf '[connection]' 'wifi.powersave=3'
  conf "$d" "$2"
  echo "$d"
}
d="$(suja trava-nao 'ENERGIA_TRAVA="nao"')"; roda "$d" aplicar > "$T/a.txt" 2>&1
igual "ENERGIA_TRAVA=nao: a trava segue solta e o resto é aplicado" "$(cat "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode") $(grep -c '^bateria' "$T/a.txt") $(grep -c '^gpu\|^wifi\|^cabo' "$T/a.txt")" "0 0 5"
d="$(suja gpu-nao 'ENERGIA_GPU_BOOST="nao"')"; roda "$d" aplicar > "$T/a.txt" 2>&1
igual "ENERGIA_GPU_BOOST=nao: o powerd fica como está e o resto é aplicado" "$(grep -c systemctl "$d/falso/chamadas.log") $(grep -c '^gpu' "$T/a.txt") $(grep -c '^bateria\|^wifi\|^cabo' "$T/a.txt")" "0 0 4"
d="$(suja wifi-nao 'ENERGIA_WIFI="nao"')"; roda "$d" aplicar > "$T/a.txt" 2>&1
igual "ENERGIA_WIFI=nao: nem a economia da placa nem o drop-in, e o resto é aplicado" "$(cat "$d/falso/wifi.wlan0") $([ -e "$d/99-meowsystem-wifi.conf" ] && echo criou || echo nao) $(grep -c '^wifi' "$T/a.txt") $(grep -c '^bateria\|^gpu\|^cabo' "$T/a.txt")" "on nao 0 4"
d="$(suja cabo-nao 'ENERGIA_CABO="nao"')"; roda "$d" aplicar > "$T/a.txt" 2>&1
igual "ENERGIA_CABO=nao: o EEE fica ligado e o resto é aplicado" "$(cat "$d/falso/eee.eno1") $(grep -c '^cabo' "$T/a.txt") $(grep -c '^bateria\|^gpu\|^wifi' "$T/a.txt")" "enabled 0 5"
d="$(suja tudo-nao 'ENERGIA_TRAVA="nao"
ENERGIA_GPU_BOOST="nao"
ENERGIA_WIFI="nao"
ENERGIA_CABO="nao"')"; : > "$d/falso/chamadas.log"; roda "$d" aplicar > "$T/a.txt" 2>&1
igual "as quatro em nao: nada muda e nada escreve" "[$(cat "$T/a.txt")] $(escritas "$d")" "[] 0"
d="$(suja valor-torto 'ENERGIA_WIFI="talvez"')"; roda "$d" aplicar > "$T/a.txt" 2>&1
igual "valor que não é sim nem nao vale sim" "$(cat "$d/falso/wifi.wlan0")" "off"
d="$(suja como-o-bash "ENERGIA_WIFI=\"sim\"
  ENERGIA_WIFI=\"nao\"
ENERGIA_CABO='nao' # aspas simples
ENERGIA_TRAVA=nao")"; roda "$d" aplicar > "$T/a.txt" 2>&1
igual "a conf se lê como o bash a lê: a última linha vence, com espaço antes, aspas simples ou sem aspas" \
  "$(cat "$d/falso/wifi.wlan0") $(cat "$d/falso/eee.eno1") $(cat "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode")" "on enabled 0"

printf '\n5. NetworkManager\n'
POP=(usr/lib/NetworkManager/conf.d/default-wifi-powersave-on.conf '[connection]' 'wifi.powersave = 3')
RITUAL=(etc/NetworkManager/conf.d/zz-aurora-wifi-powersave.conf '[connection.aurora-wifi-powersave]' 'match-device=type:wifi' 'wifi.powersave=2')
ANTIGO=(etc/NetworkManager/conf.d/99-meowsystem-wifi.conf '[connection]' 'wifi.powersave=2')
nm_caso() {
  local d; d="$(nova "$1")"; com "$d" id NetworkManager nmcli iw logger
  wifi "$d" wlan0 up off
  echo "$d"
}
d="$(nm_caso nm-medido)"
nmconf "$d" "${POP[@]}"; nmconf "$d" "${RITUAL[@]}"; nmconf "$d" "${ANTIGO[@]}"
: > "$d/falso/chamadas.log"; roda "$d" aplicar > "$T/a.txt" 2> "$T/e.txt"; rc=$?
igual "o caso medido (Pop 3, Ritual 2 em seção própria, 99 do Meow): efetivo 2, rc 0, só o 99 antigo sai" \
  "$rc [$(cat "$T/a.txt")] [$(cat "$T/e.txt")] $([ -e "$(nmantigo "$d")" ] && echo antigo-ficou || echo antigo-saiu) $([ -e "$(nmcaminho "$d")" ] && echo escreveu || echo nao-escreveu)" \
  "0 [wifi: removido o 99-meowsystem-wifi.conf antigo do Meow] [] antigo-saiu nao-escreveu"
: > "$d/falso/chamadas.log"; roda "$d" aplicar > "$T/a.txt" 2>&1; rc=$?
igual "a 2ª passada não imprime nada, não escreve e não recarrega" "$rc [$(cat "$T/a.txt")] $(grep -c 'reload conf' "$d/falso/chamadas.log")" "0 [] 0"
d="$(nm_caso nm-so-pop)"
nmconf "$d" "${POP[@]}"
roda "$d" aplicar > "$T/a.txt" 2>&1; rc=$?
igual "só o arquivo do Pop (efetivo 3): o do Meow entra e passa a valer 2" "$rc $(cat "$T/a.txt") | $(sed -n 's/^wifi.powersave=//p' "$(nmcaminho "$d")") $(grep -c 'reload conf' "$d/falso/chamadas.log")" \
  "0 wifi: wifi.powersave=2 em zz-meowsystem-wifi-powersave.conf | 2 1"
: > "$d/falso/chamadas.log"; roda "$d" aplicar > "$T/a.txt" 2>&1
igual "e a 2ª passada dele é vazia" "[$(cat "$T/a.txt")] $(grep -c 'reload conf' "$d/falso/chamadas.log")" "[] 0"
d="$(nm_caso nm-sem-valor)"
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "sem nenhum valor de powersave, o do Meow entra" "$(cat "$T/a.txt")" "wifi: wifi.powersave=2 em zz-meowsystem-wifi-powersave.conf"
d="$(nm_caso nm-nao-casa)"
nmconf "$d" "${POP[@]}"
nmconf "$d" etc/NetworkManager/conf.d/zz-cabo.conf '[connection.cabo]' 'match-device=type:ethernet' 'wifi.powersave=2'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "seção com match-device que não casa Wi-Fi não conta" "$(cat "$T/a.txt")" "wifi: wifi.powersave=2 em zz-meowsystem-wifi-powersave.conf"
d="$(nm_caso nm-casa-pela-placa)"
nmconf "$d" "${POP[@]}"
nmconf "$d" etc/NetworkManager/conf.d/zz-placa.conf '[connection.placa]' 'match-device=interface-name:wlan0' 'wifi.powersave=2'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "seção que casa a placa pelo nome conta" "[$(cat "$T/a.txt")]" "[]"
d="$(nm_caso nm-mesmo-nome)"
nmconf "$d" usr/lib/NetworkManager/conf.d/zz-aurora-wifi-powersave.conf '[connection.aurora-wifi-powersave]' 'match-device=type:wifi' 'wifi.powersave=2'
nmconf "$d" etc/NetworkManager/conf.d/zz-aurora-wifi-powersave.conf '[connection.x]' 'match-device=type:ethernet'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "mesmo nome em /usr/lib e /etc: o de /etc sombreia o de /usr/lib (o 2 do /usr/lib deixa de valer e o do Meow entra)" "$(cat "$T/a.txt")" "wifi: wifi.powersave=2 em zz-meowsystem-wifi-powersave.conf"
d="$(nm_caso nm-arquivo-posterior)"
nmconf "$d" etc/NetworkManager/conf.d/10-a.conf '[connection.a]' 'match-device=type:wifi' 'wifi.powersave=3'
nmconf "$d" etc/NetworkManager/conf.d/20-b.conf '[connection.b]' 'match-device=type:wifi' 'wifi.powersave=2'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "seção de arquivo posterior vence a de arquivo anterior" "[$(cat "$T/a.txt")]" "[]"
nmconf "$d" etc/NetworkManager/conf.d/30-c.conf '[connection.c]' 'match-device=type:wifi' 'wifi.powersave=3'
rm "$(nmcaminho "$d")" 2>/dev/null
roda "$d" aplicar > "$T/a.txt" 2> "$T/e.txt"; rc=$?
igual "se o posterior define 3 e o do Meow (zz) é o último, o do Meow vence os outros" "$rc $(cat "$T/a.txt")" "0 wifi: wifi.powersave=2 em zz-meowsystem-wifi-powersave.conf"
d="$(nm_caso nm-connection-por-ultimo)"
nmconf "$d" etc/NetworkManager/conf.d/10-a.conf '[connection]' 'wifi.powersave=3' '' '[connection.b]' 'match-device=type:wifi' 'wifi.powersave=2'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "dentro do arquivo o [connection] simples vale por último, mesmo escrito antes" "[$(cat "$T/a.txt")]" "[]"
d="$(nm_caso nm-vencido)"
nmconf "$d" etc/NetworkManager/conf.d/zzz-vence.conf '[connection.zzz]' 'match-device=type:wifi' 'wifi.powersave=3'
roda "$d" aplicar > "$T/a.txt" 2> "$T/e.txt"; rc=$?
igual "se outro arquivo vence o drop-in, aplicar sai 1 e diz" "$rc $(grep -c 'FALHOU wifi: outro arquivo' "$T/e.txt")" "1 1"
d="$(nova sem-nm)"; com "$d" id iw
wifi "$d" wlan0 up off
nmconf "$d" "${ANTIGO[@]}"
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "sem NetworkManager não se cria drop-in nem se mexe no antigo" "[$(cat "$T/a.txt")] $([ -e "$(nmcaminho "$d")" ] && echo criou || echo nao) $([ -e "$(nmantigo "$d")" ] && echo ficou || echo saiu)" "[] nao ficou"
d="$(nm_caso nm-antigo-alheio)"
nmconf "$d" etc/NetworkManager/conf.d/99-meowsystem-wifi.conf '[connection]' 'wifi.powersave=3'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "o 99-meowsystem-wifi.conf que não é o do Meow (conteúdo diferente) não se remove" "$([ -e "$(nmantigo "$d")" ] && echo ficou || echo saiu)" "ficou"

printf '\n6. quem pode aplicar\n'
d="$(nova sem-raiz)"; com "$d" id iwconfig ethtool systemctl
tomada "$d" 1; bateria "$d" 80 "Not charging"; com_acer "$d" 0
wifi "$d" wlan0 up on; cabo "$d" eno1 1 1000 "enabled"; powerd "$d" "" ""
FALSO_UID=1000 roda "$d" aplicar > "$T/a.txt" 2>&1; rc=$?
igual "aplicar sem root recusa (rc 1), diz por quê e não muda nada" \
  "$rc $(grep -c 'precisa de root' "$T/a.txt") $(cat "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode") $(cat "$d/falso/wifi.wlan0") $(cat "$d/falso/eee.eno1") $(grep -vc '^$' "$d/falso/chamadas.log")" "1 1 0 on enabled 0"
d="$(nova teimoso)"; com "$d" id iwconfig ethtool
wifi "$d" wlan0 up on; cabo "$d" eno1 1 1000 "enabled"; : > "$d/falso/teimoso"
roda "$d" aplicar > "$T/a.txt" 2> "$T/e.txt"; rc=$?
igual "se a economia e o EEE não desligam, aplicar sai 1 e diz o que falhou" "$rc $(grep -c 'FALHOU wifi' "$T/e.txt") $(grep -c 'FALHOU cabo' "$T/e.txt")" "1 1 1"
d="$(nova trava-teimosa)"; com "$d" id
tomada "$d" 0; bateria "$d" 60 Discharging; com_acer "$d" 0; chmod a-w "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode"
if [ "$(id -u)" = 0 ]; then echo "pula: root escreve em arquivo sem permissão"
else
  roda "$d" aplicar > "$T/a.txt" 2> "$T/e.txt"; rc=$?
  igual "se a trava não pega, aplicar sai 1 e diz" "$rc $(grep -c 'FALHOU bateria' "$T/e.txt")" "1 1"
fi
d="$(nova raiz-troca)"; com "$d" id
bateria "$d" 37 FalsoMarcador; com_acer "$d" 1
if env -i PATH="$d/bin" "$BASH" -c 'exit 0' && unshare -Ur true 2>/dev/null; then
  fora="$(roda "$d" estado | sed -n 3p)"
  como_root="$(unshare -Ur env -i PATH="$d/bin" FALSO_UID=0 MEOW_ENERGIA_SYS="$d/sys" "$BASH" "$ENERGIA" estado 2>&1 | grep -c FalsoMarcador)"
  igual "fora do root o sysfs falso vale; como root a variável é ignorada" "$fora $como_root" "bateria_status=FalsoMarcador 0"
else
  echo "pula: sem unshare -Ur nesta máquina (a variável do sysfs só vale fora do root)"
fi

printf '\n7. o verbo da ponte\n'
SIS="$T/sis"; BASE="$SIS/usr/local/lib/meowsystem"; mkdir -p "$BASE" "$T/falso-ponte"
PONTE="$T/ponte-brinquedo.sh"
sed -e "s#^export PATH=.*#export PATH=\"$T/falso-ponte:/usr/bin:/bin\"#" -e 's/ -o root -g root//g' \
    -e "s#/usr/local/lib/meowsystem#$BASE#g" "$PONTE_FONTE" > "$PONTE"
cat > "$BASE/energia.sh" <<FIM
#!/bin/bash
printf '%s\n' "\$*" > "$T/energia-args"
env | grep '^MEOW_' > "$T/energia-env"
exit 0
FIM
chmod +x "$BASE/energia.sh"
: > "$T/energia-args"
env MEOW_ENERGIA_SYS=/tmp/outra MEOW_ENERGIA_CONF=/tmp/outra.conf MEOW_ENERGIA_NM_RAIZ=/tmp/x bash "$PONTE" energia-aplicar > "$T/saida" 2>&1; rc=$?
igual "energia-aplicar chama o energia.sh instalado com um único argumento: aplicar" "$rc $(cat "$T/energia-args")" "0 aplicar"
igual "e o ambiente de quem chamou não entra: nenhuma variável MEOW_ chega ao energia.sh" "[$(cat "$T/energia-env")]" "[]"
: > "$T/energia-args"
bash "$PONTE" energia-aplicar estado > "$T/saida" 2>&1; rc=$?
igual "com argumento, a ponte recusa e não chama nada" "$rc $(grep -c 'não aceita argumento' "$T/saida") [$(cat "$T/energia-args")]" "2 1 []"
bash "$PONTE" energia > "$T/saida" 2>&1; rc=$?
igual "o verbo é energia-aplicar, nenhum outro nome chama o script" "$rc $(grep -c 'verbo desconhecido' "$T/saida")" "2 1"
ln -sf "$BASE/energia.sh" "$BASE/energia-link.sh"
rm "$BASE/energia.sh"; ln -s /bin/true "$BASE/energia.sh"
bash "$PONTE" energia-aplicar > "$T/saida" 2>&1; rc=$?
igual "se o energia.sh for um link, a ponte não o roda" "$rc $(grep -c 'não está instalada' "$T/saida")" "3 1"
rm -f "$BASE/energia.sh" "$BASE/energia-link.sh"
bash "$PONTE" energia-aplicar > "$T/saida" 2>&1; rc=$?
igual "sem o energia.sh instalado, a ponte diz que falta o Instalar tudo (rc 3)" "$rc $(grep -c 'Instalar tudo' "$T/saida")" "3 1"
regra="$(SUDO_USER=fulano bash "$PONTE_FONTE" regra-sudo)"
confere "a regra do sudo libera o verbo energia-aplicar, sem curinga" 'grep -qF "ponte_root.sh energia-aplicar," <<< "$regra" && ! grep -vE "^\s*#" <<< "$regra" | grep -q "\*"'
confere "e não libera o energia.sh direto" '! grep -q "energia.sh" <<< "$regra"'

printf '\n8. a etapa do install e o doctor\n'
CASA="$T/casa"; mkdir -p "$CASA/.local/state/meowsystem"
mkdir -p "$T/ponte-etapa" "$T/falso-etapa"
PONTE_E="$T/ponte-etapa/ponte_root.sh"
cat > "$PONTE_E" <<FIM
#!/bin/bash
case "\${1:-}" in
  estado) exit 0 ;;
  energia-aplicar) echo "bateria: trava de 80% ligada"; : > "$T/aplicou"; exit 0 ;;
esac
exit 2
FIM
chmod +x "$PONTE_E"
printf 'energia-aplicar)\n' >> "$PONTE_E"
cat > "$T/falso-etapa/sudo" <<FIM
#!/bin/sh
[ "\$1" = -n ] && shift
exec "\$@"
FIM
chmod +x "$T/falso-etapa/sudo"
mkdir -p "$T/etapa-casa"
etapa() {
  env -u DBUS_SESSION_BUS_ADDRESS -u XDG_RUNTIME_DIR HOME="$CASA" PATH="$T/falso-etapa:$PATH" MEOW_ESTADO="$CASA/.local/state/meowsystem" \
      MEOW_CONF="$T/etapa.conf" MEOW_PONTE="${PONTE_USADA:-$PONTE_E}" MEOW_ENERGIA_ESTADO="$T/estado-falso.sh" MEOW_SO_LE= "$@" \
      bash "$ETAPA" ${ACAO_ETAPA:-aplicar} > "$T/saida" 2>&1
}
estado_falso() { printf '#!/bin/bash\nprintf "%%s\\n" %s\n' "$*" > "$T/estado-falso.sh"; }
: > "$T/etapa.conf"

estado_falso "bateria=trava80" "wifi=off" "cabo_eee=off" "gpu_boost=on"
ACAO_ETAPA=aplicar etapa; rc=$?
igual "estado todo em ordem: a etapa diz ok, sai 0 e não chama a ponte" "$rc $(grep -c ' ok ' "$T/saida") $([ -e "$T/aplicou" ] && echo chamou || echo nao)" "0 1 nao"
rm -f "$T/aplicou"
for caso in "bateria=livre|trava" "bateria=furada|furou" "wifi=on|Wi-Fi" "cabo_eee=on|EEE" "gpu_boost=off|nvidia-powerd"; do
  estado_falso "${caso%%|*}"
  ACAO_ETAPA=conferir etapa; rc=$?
  igual "${caso%%|*}: o conferir (doctor) acusa e sai 1, sem chamar a ponte" "$rc $(grep -c "${caso##*|}" "$T/saida") $([ -e "$T/aplicou" ] && echo chamou || echo nao)" "1 1 nao"
  ACAO_ETAPA=aplicar etapa; rc=$?
  igual "${caso%%|*}: aplicar chama a ponte e sai 1 (mudou)" "$rc $([ -e "$T/aplicou" ] && echo chamou || echo nao)" "1 chamou"
  rm -f "$T/aplicou"
done
for par in "bateria=livre|ENERGIA_TRAVA" "bateria=furada|ENERGIA_TRAVA" "wifi=on|ENERGIA_WIFI" "cabo_eee=on|ENERGIA_CABO" "gpu_boost=off|ENERGIA_GPU_BOOST"; do
  estado_falso "${par%%|*}"; rm -f "$T/aplicou"
  ACAO_ETAPA=aplicar etapa "${par##*|}=nao"; rc=$?
  igual "${par%%|*} com ${par##*|}=nao: nada a fazer, não chama a ponte" "$rc $([ -e "$T/aplicou" ] && echo chamou || echo nao)" "0 nao"
done
estado_falso "bateria=livre"; rm -f "$T/aplicou"
ACAO_ETAPA=aplicar etapa ENERGIA_TRAVA=100; rc=$?
igual "bateria=livre com ENERGIA_TRAVA=100 é o pedido: a etapa diz ok e não chama a ponte" "$rc $([ -e "$T/aplicou" ] && echo chamou || echo nao)" "0 nao"
PONTE_USADA="$T/nao-existe" ACAO_ETAPA=aplicar etapa; rc=$?
igual "sem a ponte root a etapa pula (rc 3), sem erro" "$rc $(grep -c 'ponte root' "$T/saida")" "3 1"
mkdir -p "$T/ponte-velha"; printf '#!/bin/bash\nexit 0\n' > "$T/ponte-velha/ponte_root.sh"; chmod +x "$T/ponte-velha/ponte_root.sh"
PONTE_USADA="$T/ponte-velha/ponte_root.sh" ACAO_ETAPA=aplicar etapa; rc=$?
igual "com ponte de antes do verbo a etapa pula (rc 3) e manda renovar" "$rc $(grep -c 'renova' "$T/saida")" "3 1"

printf '\n9. a fiação\n'
confere "o meow.conf.exemplo tem as quatro chaves, com o padrão de fábrica" \
  'grep -qE "^ENERGIA_TRAVA=\"80\" +# 50 a 100 \| nao" "$RAIZ/meow.conf.exemplo" && for k in GPU_BOOST WIFI CABO; do grep -qE "^ENERGIA_$k=\"sim\" +# sim \| nao" "$RAIZ/meow.conf.exemplo" || exit 1; done'
confere "o install tem a etapa_energia, que chama o energia_etapa.sh aplicar" \
  'sed -n "/^etapa_energia()/,/^}/p" "$RAIZ/install.sh" | grep -q "energia_etapa.sh\" aplicar" && sed -n "/local etapas=(/,/)/p" "$RAIZ/install.sh" | grep -q etapa_energia'
confere "a etapa_ponte_root instala o energia.sh (0755) e a regra de udev (0644), e a remove com a ponte" \
  'sed -n "/^etapa_ponte_root()/,/^}/p" "$RAIZ/install.sh" | grep -q "install -m 755 -o root -g root \"\$energia_origem\" \"\$energia\"" && sed -n "/^etapa_ponte_root()/,/^}/p" "$RAIZ/install.sh" | grep -q "install -m 644 -o root -g root \"\$udev_origem\" \"\$udev\"" && sed -n "/^etapa_ponte_root()/,/^}/p" "$RAIZ/install.sh" | grep -q "sudo rm -f .*\"\$udev\""'
confere "a regra de udev roda o aplicar na troca da tomada, e só nela" \
  '[ "$(grep -c . "$RAIZ/dados/ponte/49-meowsystem-energia.rules")" = 1 ] && grep -qxF "ACTION==\"change\", SUBSYSTEM==\"power_supply\", ATTR{type}==\"Mains\", RUN+=\"/usr/local/lib/meowsystem/energia.sh aplicar\"" "$RAIZ/dados/ponte/49-meowsystem-energia.rules"'
confere "o doctor tem a conferência e o conserto, e o conserto sai da lista quando falta a ponte" \
  'grep -q "^chk_energia()" "$RAIZ/scripts/meow" && grep -q "^fix_energia()" "$RAIZ/scripts/meow" && grep -q "^VERIFICAVEIS=(.* energia " "$RAIZ/scripts/meow" && grep -q "SEM_CONSERTO=\" .* energia " "$RAIZ/scripts/meow" && grep -q "^  \[energia\]=" "$RAIZ/scripts/meow"'
confere "o painel põe as quatro chaves na página, com o mesmo nome do exemplo" \
  'for k in TRAVA GPU_BOOST WIFI CABO; do grep -q "c: \"ENERGIA_$k\", r: \"$(grep -B3 "^ENERGIA_$k=" "$RAIZ/meow.conf.exemplo" | sed -n "s/^# @ //p")\"" "$RAIZ/scripts/app/pagina/lugares.js" || exit 1; done'
confere "o energia.sh não tem comentário" '! grep -nE "^\s*#[^!]" "$ENERGIA"'
confere "nenhum dos dois cita hostname nem modelo de máquina" '! grep -niE "nitro|portatil|portátil|andromeda|spellbook|meow-portatil|ANV15|AN515|predator" "$ENERGIA" "$ETAPA"'

[ "$falhas" = 0 ] && echo "energia: tudo verde" || echo "energia: $falhas caso(s) falharam"
[ "$falhas" = 0 ]
