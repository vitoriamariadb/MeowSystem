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
case "$*" in
  "show -p MainPID --value com.system76.PowerDaemon.service") cat "$FALSO/s76-pid" 2>/dev/null; exit 0 ;;
  "is-active --quiet nbfc_service.service") [ -e "$FALSO/nbfc-ativo" ]; exit $? ;;
  "restart nbfc_service.service")
    if [ -e "$FALSO/nbfc-recusa" ] && grep -q "(Meow" "$FALSO/../nm/etc/nbfc/nbfc.json"; then rm -f "$FALSO/nbfc-ativo"; exit 1; fi
    : > "$FALSO/nbfc-ativo"; exit 0 ;;
esac
case "$1" in
  cat) [ -e "$FALSO/powerd-existe" ] ;;
  is-enabled) [ -e "$FALSO/powerd-habilitado" ] ;;
  is-active) [ -e "$FALSO/powerd-ativo" ] ;;
  enable) : > "$FALSO/powerd-habilitado" ;;
  start) : > "$FALSO/powerd-ativo" ;;
esac
FIM
cat > "$FALSOS/busctl" <<'FIM'
#!/bin/bash
echo "busctl $*" >> "$FALSO/chamadas.log"
case "${@: -1}" in
  Performance|Balanced|Battery) [ -e "$FALSO/s76-teimoso" ] || echo "${@: -1}" > "$FALSO/s76" ;;
esac
FIM
cat > "$FALSOS/system76-power" <<'FIM'
#!/bin/bash
echo "system76-power $*" >> "$FALSO/chamadas.log"
[ "$1" = profile ] && [ -e "$FALSO/s76" ] || exit 1
printf 'Power Profile: %s\nCPU: ok\n' "$(cat "$FALSO/s76")"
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
echo "nvidia-smi $*" >> "$FALSO/chamadas.log"
case "$1" in
  -pm) [ -e "$FALSO/teimoso" ] || echo Enabled > "$FALSO/nvidia-pm"; exit 0 ;;
  --query-gpu=persistence_mode) cat "$FALSO/nvidia-pm" 2>/dev/null || echo Enabled ;;
  *) echo "92.75, 95.00" ;;
esac
FIM
cat > "$FALSOS/dbus-monitor" <<'FIM'
#!/bin/bash
echo "dbus-monitor $*" >> "$FALSO/chamadas.log"
while IFS= read -r l; do case "$l" in "pausa "*) /bin/sleep "${l#pausa }" ;; *) printf '%s\n' "$l" ;; esac; done < "$FALSO/sinais"
FIM
cat > "$FALSOS/nbfc" <<'FIM'
#!/bin/bash
echo "nbfc $*" >> "$FALSO/chamadas.log"
[ "$1 $2" = "config -s" ] || exit 1
for p in usr/share var/lib; do
  [ -f "$FALSO/../nm/$p/nbfc/configs/$3.json" ] || continue
  printf '{\n  "SelectedConfigId": "%s"\n}' "$3" > "$FALSO/../nm/etc/nbfc/nbfc.json"; exit 0
done
exit 1
FIM
chmod +x "$FALSOS"/*

nova() {
  local d="$T/$1" u
  mkdir -p "$d/nm/etc/NetworkManager/conf.d" "$d/sys/class/net/lo" "$d/sys/class/net/docker0" "$d/sys/class/power_supply" "$d/bin" "$d/falso"
  echo 1 > "$d/sys/class/net/docker0/type"
  for u in cat grep sed awk head dirname find sort rm mkdir mv flock; do ln -s "$(command -v "$u")" "$d/bin/$u"; done
  : > "$d/falso/chamadas.log"
  echo boot-1 > "$d/boot"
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
      MEOW_ENERGIA_REARME="$d/falso/rearme" MEOW_ENERGIA_LOCK="$d/falso/lock" MEOW_ENERGIA_VAR="$d/var" MEOW_ENERGIA_BOOT="$d/boot" \
      MEOW_ENERGIA_CPUINFO="$d/cpuinfo" MEOW_ENERGIA_STAT="$d/stat" MEOW_ENERGIA_TURBO_LACO="$d/falso/laco" "$BASH" "$ENERGIA" "$@"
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
printf '#!/bin/bash\necho "logger $*" >> "%s/logger.log"\n' "$T/falso-ponte" > "$T/falso-ponte/logger"; chmod +x "$T/falso-ponte/logger"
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
igual "a anotação da ponte vai para o logger falso do teste, nunca para o journal da máquina" "$(grep -c 'logger -t meowsystem-ponte -p auth.notice -- energia-aplicar' "$T/falso-ponte/logger.log" 2>/dev/null)" "1"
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
  acer-instalar) : > "$T/acerinstalou"; exit "\${ACER_RC:-0}" ;;
esac
exit 2
FIM
chmod +x "$PONTE_E"
printf 'energia-aplicar)\nacer-instalar)\n' >> "$PONTE_E"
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

printf '\n10. o perfil: o applet manda, o Meow mantém\n'
s76() { echo "$2" > "$1/falso/s76"; }
cpus() {
  local i p
  for i in 0 1; do
    p="$1/sys/devices/system/cpu/cpu$i/cpufreq"; mkdir -p "$p"
    echo "$2" > "$p/scaling_driver"; echo "$3" > "$p/scaling_governor"
    echo "performance powersave schedutil ondemand" > "$p/scaling_available_governors"
    if [ -n "$4" ]; then
      echo "$4" > "$p/energy_performance_preference"
      echo "default performance balance_performance balance_power power" > "$p/energy_performance_available_preferences"
    fi
    echo "$5" > "$p/scaling_max_freq"; echo "${6:-$5}" > "$p/cpuinfo_max_freq"
  done
}
boost() { mkdir -p "$1/sys/devices/system/cpu/cpufreq"; echo "$2" > "$1/sys/devices/system/cpu/cpufreq/boost"; }
plataforma() {
  mkdir -p "$1/sys/firmware/acpi"
  echo "$3" > "$1/sys/firmware/acpi/platform_profile_choices"
  echo "$2" > "$1/sys/firmware/acpi/platform_profile"
}
lido() { cat "$1/sys/devices/system/cpu/cpu0/cpufreq/$2"; }
maquina() {
  local d; d="$(nova "$1")"; com "$d" id busctl system76-power logger
  tomada "$d" 1; bateria "$d" 90 Charging
  s76 "$d" Balanced; cpus "$d" amd-pstate-epp powersave balance_power 2000000 4000000; boost "$d" 0
  plataforma "$d" balanced "low-power quiet balanced balanced-performance performance"
  echo "$d"
}

d="$(maquina perfil-tomada)"
roda "$d" aplicar > "$T/a1.txt" 2>&1; rc=$?
igual "na tomada, sem escolha: o padrão da conf (desempenho) vai ao system76-power, ao governor, ao boost, à velocidade e à plataforma" \
  "$rc $(cat "$T/a1.txt" | tr '\n' '|')" \
  "0 perfil: desempenho no system76-power (era equilibrado)|perfil: governor performance em 2 núcleos|perfil: boost da CPU ligado|perfil: plataforma em performance (era balanced)|perfil: velocidade máxima destravada em 2 núcleos|"
igual "o system76-power foi trocado pelo D-Bus do sistema" "$(grep -c '^busctl --system call com.system76.PowerDaemon /com/system76/PowerDaemon com.system76.PowerDaemon Performance$' "$d/falso/chamadas.log")" "1"
igual "o estado lido depois: governor, boost, teto e plataforma" "$(lido "$d" scaling_governor) $(cat "$d/sys/devices/system/cpu/cpufreq/boost") $(lido "$d" scaling_max_freq) $(cat "$d/sys/firmware/acpi/platform_profile")" "performance 1 4000000 performance"
: > "$d/falso/chamadas.log"
roda "$d" aplicar > "$T/a2.txt" 2>&1; rc=$?
igual "a 2ª passada é vazia e não escreve nada" "$rc [$(cat "$T/a2.txt")] $(grep -c 'busctl.* \(Performance\|Balanced\|Battery\)$' "$d/falso/chamadas.log")" "0 [] 0"
igual "o estado diz o perfil, o alvo, a plataforma e que nada está solto" "$(roda "$d" estado | tr '\n' ' ')" \
  "bateria=sem-suporte bateria_carga=90 bateria_status=Charging perfil=desempenho plataforma=performance perfil_alvo=desempenho perfil_solto=nao "

d="$(maquina perfil-bateria)"; tomada "$d" 0; bateria "$d" 60 Discharging
s76 "$d" Performance; cpus "$d" amd-pstate-epp performance performance 4000000; plataforma "$d" balanced-performance "low-power balanced balanced-performance"
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "na bateria, sem escolha: o padrão da conf (equilibrado) e o governor, o EPP e a plataforma dele" \
  "$(cat "$T/a.txt" | tr '\n' '|') $(cat "$d/falso/s76") $(lido "$d" scaling_governor) $(lido "$d" energy_performance_preference) $(cat "$d/sys/firmware/acpi/platform_profile")" \
  "perfil: equilibrado no system76-power (era desempenho)|perfil: governor powersave em 2 núcleos|perfil: EPP balance_performance em 2 núcleos|perfil: boost da CPU ligado|perfil: plataforma em balanced (era balanced-performance)| Balanced powersave balance_performance balanced"
conf "$d" 'ENERGIA_PERFIL_BATERIA="economia"'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "ENERGIA_PERFIL_BATERIA=economia: system76 Battery, EPP balance_power, plataforma low-power" \
  "$(cat "$d/falso/s76") $(lido "$d" energy_performance_preference) $(cat "$d/sys/firmware/acpi/platform_profile")" "Battery balance_power low-power"

d="$(maquina escolha-do-applet)"; com "$d" systemctl
roda "$d" aplicar > /dev/null 2>&1
s76 "$d" Battery
roda "$d" aplicar > "$T/a.txt" 2>&1; rc=$?
igual "o perfil que o applet pôs na tomada vale: o Meow o guarda, não o desfaz, e leva o resto ao perfil escolhido" \
  "$rc $(cat "$T/a.txt" | tr '\n' '|') $(cat "$d/falso/s76")" \
  "0 perfil: a escolha do applet (economia, na tomada) fica guardada|perfil: governor powersave em 2 núcleos|perfil: plataforma em low-power (era performance)| Battery"
confere "a escolha fica num arquivo que só o root escreve, com o valor e a conf de quando foi feita" \
  'grep -qx "escolha_tomada=economia" "$d/var/energia-perfil" && grep -qx "escolha_tomada_conf=desempenho" "$d/var/energia-perfil"'
for i in 1 2 3; do roda "$d" aplicar > "$T/a$i.txt" 2>&1; done
igual "três passadas depois (o watchdog), a escolha segue e as passadas são vazias" "$(cat "$d/falso/s76") [$(cat "$T/a1.txt" "$T/a2.txt" "$T/a3.txt")]" "Battery []"
echo 4321 > "$d/falso/s76-pid"; s76 "$d" Balanced
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "o system76-power que a atualização reinicia nasce Balanced, e a escolha volta sem virar escolha nova" \
  "$(cat "$d/falso/s76") $(grep -c 'fica guardada' "$T/a.txt") $(grep -c 'economia no system76-power' "$T/a.txt")" "Battery 0 1"
echo boot-2 > "$d/boot"; s76 "$d" Balanced
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "depois do boot o system76-power nasce Balanced e a escolha volta, sem virar escolha nova" \
  "$(cat "$d/falso/s76") $(grep -c 'fica guardada' "$T/a.txt") $(grep -c 'economia no system76-power' "$T/a.txt")" "Battery 0 1"
tomada "$d" 0; bateria "$d" 70 Discharging
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "na bateria a escolha da tomada não vale: volta o padrão da bateria (equilibrado)" "$(cat "$d/falso/s76")" "Balanced"
tomada "$d" 1
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "de volta à tomada, a escolha dela volta" "$(cat "$d/falso/s76")" "Battery"
conf "$d" 'ENERGIA_PERFIL_TOMADA="equilibrado"'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "mudar a chave na conf vence a escolha de antes" "$(cat "$d/falso/s76") $(grep -c '^escolha_tomada=$' "$d/var/energia-perfil")" "Balanced 1"

d="$(maquina troca-no-meio)"
roda "$d" aplicar > /dev/null 2>&1
s76 "$d" Battery; tomada "$d" 0; bateria "$d" 70 Discharging
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "o perfil trocado entre a tomada e a bateria não vira escolha da bateria: o padrão dela vale" \
  "$(cat "$d/falso/s76") $(grep -c 'fica guardada' "$T/a.txt") $(grep -c '^escolha_bateria=$' "$d/var/energia-perfil")" "Balanced 0 1"

d="$(maquina conf-nao)"; conf "$d" 'ENERGIA_PERFIL_TOMADA="nao"'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "ENERGIA_PERFIL_TOMADA=nao e nenhuma escolha: o perfil, o governor e a plataforma ficam como estão, e só a velocidade presa pelo daemon é destravada" \
  "[$(cat "$T/a.txt")] $(cat "$d/falso/s76") $(lido "$d" scaling_governor) $(cat "$d/sys/firmware/acpi/platform_profile")" "[perfil: velocidade máxima destravada em 2 núcleos] Balanced powersave balanced"
s76 "$d" Performance
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "com a chave em nao, a escolha do applet ainda é guardada e mantida" "$(cat "$d/falso/s76") $(grep -c 'fica guardada' "$T/a.txt")" "Performance 1"

d="$(maquina daemon-teimoso)"; : > "$d/falso/s76-teimoso"
roda "$d" aplicar > "$T/a.txt" 2>"$T/e.txt"; rc=$?
igual "se o system76-power não obedece, aplicar diz e sai 1" "$rc $(grep -c 'o system76-power não foi para desempenho' "$T/e.txt")" "1 1"
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "e o que ele deixou não vira escolha de quem usa" "$(grep -c 'fica guardada' "$T/a.txt") $(grep -c '^escolha_tomada=$' "$d/var/energia-perfil")" "0 1"

d="$(maquina sem-escolha-torta)"
mkdir -p "$d/var"; printf 'boot=boot-1\nultimo_fonte=tomada\nultimo_perfil=desempenho\nescolha_tomada=$(touch %s/invadiu)\nescolha_tomada_conf=desempenho\n' "$T" > "$d/var/energia-perfil"
s76 "$d" Performance
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "valor torto no arquivo da escolha não é perfil nem comando: é ignorado, sem aviso de perfil e sem troca" "$([ -e "$T/invadiu" ] && echo invadiu || echo nao) $(cat "$d/falso/s76") $(grep -c 'system76-power\|FALHOU\|guardada' "$T/a.txt")" "nao Performance 0"

d="$(maquina uma-por-vez)"
flock "$d/falso/lock" sleep 2 & segura=$!
for _ in 1 2 3 4 5 6 7 8 9 10; do flock -n "$d/falso/lock" true 2>/dev/null || break; sleep 0.1; done
inicio="$(date +%s%N)"; roda "$d" aplicar > "$T/a.txt" 2>&1; fim="$(date +%s%N)"; wait "$segura"
confere "uma passada do aplicar por vez (o boot do Meow, a do Ritual, o udev e o vigia juntos): a segunda espera a primeira largar a trava" \
  '[ $(( (fim - inicio) / 1000000 )) -ge 1200 ] && grep -q "desempenho no system76-power" "$T/a.txt"' "$(( (fim - inicio) / 1000000 )) ms; $(cat "$T/a.txt")"

d="$(maquina estado-le-a-escolha)"
roda "$d" aplicar > /dev/null 2>&1; s76 "$d" Battery; roda "$d" aplicar > /dev/null 2>&1
sed "s#/var/lib/meowsystem#$d/var#g" "$ENERGIA" > "$T/energia-sem-var.sh"
igual "o estado sem root (o applet, o doctor) lê a escolha guardada no /var/lib/meowsystem: o perfil escolhido não é solto" \
  "$(env -i PATH="$d/bin" FALSO="$d/falso" MEOW_ENERGIA_SYS="$d/sys" MEOW_ENERGIA_CONF="$d/meow.conf" MEOW_ENERGIA_BOOT="$d/boot" "$BASH" "$T/energia-sem-var.sh" estado | grep '^perfil_' | tr '\n' ' ')" \
  "perfil_alvo=economia perfil_solto=nao "

d="$(maquina estado-nao-escreve)"
roda "$d" estado > "$T/e.txt" 2>&1
igual "o estado (sem root) diz o que está solto e não cria o arquivo da escolha" "$(grep -c '^perfil_solto=sim' "$T/e.txt") $([ -e "$d/var/energia-perfil" ] && echo criou || echo nao)" "1 nao"
confere "o estado só lê: nenhuma chamada do busctl, nem método que troca o perfil" '! grep -q "^busctl" "$d/falso/chamadas.log"'

d="$(nova desktop-sem-bateria)"; com "$d" id busctl system76-power
s76 "$d" Balanced; cpus "$d" amd-pstate-epp powersave balance_performance 4000000
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "desktop (sem bateria nem tomada nas fontes) conta como tomada: desempenho" "$(cat "$d/falso/s76")" "Performance"

d="$(nova sem-daemon)"; com "$d" id
tomada "$d" 1; bateria "$d" 90 Charging; cpus "$d" amd-pstate-epp powersave balance_power 2000000 4000000
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "sem system76-power o governor e o EPP seguem o padrão da conf, e a velocidade presa não é mexida (o defeito é do daemon)" \
  "$(lido "$d" scaling_governor) $(lido "$d" scaling_max_freq) $([ -e "$d/var/energia-perfil" ] && echo guardou || echo nao)" "performance 2000000 nao"

d="$(nova cpu-passivo)"; com "$d" id busctl system76-power
tomada "$d" 0; bateria "$d" 50 Discharging; s76 "$d" Performance; cpus "$d" acpi-cpufreq performance "" 4000000
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "driver que não é pstate ativo: equilibrado nunca vira powersave (que prende em frequência mínima): vira schedutil, sem EPP" \
  "$(lido "$d" scaling_governor) $(ls "$d/sys/devices/system/cpu/cpu0/cpufreq/" | grep -c energy)" "schedutil 0"

d="$(maquina intel)"; rm -rf "$d/sys/devices/system/cpu/cpufreq"; mkdir -p "$d/sys/devices/system/cpu/intel_pstate"; echo 1 > "$d/sys/devices/system/cpu/intel_pstate/no_turbo"; echo active > "$d/sys/devices/system/cpu/intel_pstate/status"
cpus "$d" intel_pstate powersave balance_power 4000000
roda "$d" aplicar > /dev/null 2>&1
igual "Intel: o boost é o no_turbo ao contrário (desempenho põe 0)" "$(cat "$d/sys/devices/system/cpu/intel_pstate/no_turbo")" "0"

d="$(maquina economia-nao-destrava)"; conf "$d" 'ENERGIA_PERFIL_TOMADA="economia"'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "economia não destrava a velocidade (o daemon a baixa de propósito) nem liga o boost" "$(lido "$d" scaling_max_freq) $(cat "$d/sys/devices/system/cpu/cpufreq/boost")" "2000000 0"

d="$(maquina plataforma-acer)"; mkdir -p "$d/sys/module/acer_wmi"
roda "$d" aplicar > /dev/null 2>&1
igual "onde o acer_wmi é o dono, o desempenho nunca tenta o performance (o EC dá EIO e às vezes cola o Turbo): fica no balanced-performance" "$(cat "$d/sys/firmware/acpi/platform_profile")" "balanced-performance"
d="$(maquina plataforma-livre)"
roda "$d" aplicar > /dev/null 2>&1
igual "onde nada o impede, o desempenho vai ao mais alto que a leitura confirma" "$(cat "$d/sys/firmware/acpi/platform_profile")" "performance"
d="$(maquina plataforma-recusa)"; mkdir -p "$d/sys/module/acer_wmi"; echo low-power > "$d/sys/firmware/acpi/platform_profile"; chmod 444 "$d/sys/firmware/acpi/platform_profile"
roda "$d" aplicar > "$T/a.txt" 2>"$T/e.txt"; rc=$?
if [ "$(id -u)" != 0 ]; then
  igual "plataforma que recusa a escrita (EIO) e está num valor que a escolha não admite: aplicar diz e sai 1" "$rc $(grep -c 'a plataforma não aceitou' "$T/e.txt")" "1 1"
  chmod 644 "$d/sys/firmware/acpi/platform_profile"; echo balanced > "$d/sys/firmware/acpi/platform_profile"; chmod 444 "$d/sys/firmware/acpi/platform_profile"
  roda "$d" aplicar > "$T/a.txt" 2>"$T/e.txt"; rc=$?
  igual "recusa, mas já num valor da escolha (o teto que o Acer aceita): fica calado" "$rc [$(cat "$T/e.txt")]" "0 []"
  igual "o valor que a plataforma recusou fica lembrado: o estado não acusa perfil solto" "$(roda "$d" estado | grep '^perfil_solto')" "perfil_solto=nao"
  chmod 644 "$d/sys/firmware/acpi/platform_profile"
  roda "$d" aplicar > "$T/a.txt" 2>&1
  igual "no mesmo boot, na mesma fonte e no mesmo perfil o valor recusado não é tentado de novo" "[$(cat "$T/a.txt")] $(cat "$d/sys/firmware/acpi/platform_profile")" "[] balanced"
  echo boot-2 > "$d/boot"
  roda "$d" aplicar > "$T/a.txt" 2>&1
  igual "no boot seguinte a recusa é esquecida e o valor é tentado de novo" "$(grep -c 'plataforma em balanced-performance' "$T/a.txt") $(cat "$d/sys/firmware/acpi/platform_profile")" "1 balanced-performance"
fi

d="$(maquina persistencia)"; echo Disabled > "$d/falso/nvidia-pm"; com "$d" nvidia-smi
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "persistência da NVIDIA desligada: liga e diz" "$(grep -c 'persistência da NVIDIA ligada' "$T/a.txt") $(cat "$d/falso/nvidia-pm")" "1 Enabled"
echo Disabled > "$d/falso/nvidia-pm"; conf "$d" 'ENERGIA_GPU_PERSISTENTE="nao"'
roda "$d" aplicar > "$T/a.txt" 2>&1
igual "ENERGIA_GPU_PERSISTENTE=nao: não toca" "$(grep -c persist "$T/a.txt") $(cat "$d/falso/nvidia-pm")" "0 Disabled"

d="$(nova versao)"
igual "o verbo versao diz 2 (o que o Ritual confere) e o verbo trava diz o alvo da conf" "$(roda "$d" versao) $(roda "$d" trava)" "2 80"

for tipo in acer kernel desktop; do
  d="$(nova inteira-$tipo)"; com "$d" id busctl system76-power logger iwconfig ethtool systemctl nmcli nvidia-smi NetworkManager
  s76 "$d" Balanced; echo Disabled > "$d/falso/nvidia-pm"; cabo "$d" eno1 1 1000 "enabled - active"
  case "$tipo" in
    acer) tomada "$d" 1; bateria "$d" 80 "Not charging"; com_acer "$d" 0; powerd "$d" "" ""; wifi "$d" wlan0 up on
          cpus "$d" amd-pstate-epp powersave balance_power 2000000 4000000; boost "$d" 0; mkdir -p "$d/sys/module/acer_wmi"
          plataforma "$d" balanced "low-power quiet balanced balanced-performance performance" ;;
    kernel) tomada "$d" 0; bateria "$d" 60 Discharging; com_kernel "$d" 100 96; powerd "$d" 1 1
          cpus "$d" intel_pstate performance performance 4000000; mkdir -p "$d/sys/devices/system/cpu/intel_pstate"
          echo 1 > "$d/sys/devices/system/cpu/intel_pstate/no_turbo"; echo active > "$d/sys/devices/system/cpu/intel_pstate/status"
          plataforma "$d" performance "low-power balanced performance" ;;
    desktop) cpus "$d" amd-pstate-epp powersave balance_performance 4000000 ;;
  esac
  roda "$d" aplicar > "$T/a1.txt" 2>&1; rc1=$?
  : > "$d/falso/chamadas.log"
  roda "$d" aplicar > "$T/a2.txt" 2>&1; rc2=$?
  igual "máquina inteira ($tipo): a 1ª passada muda, a 2ª não imprime, não escreve e não troca o perfil" \
    "$rc1 $([ -s "$T/a1.txt" ] && echo mudou) $rc2 [$(cat "$T/a2.txt")] $(escritas "$d") $(grep -cE 'busctl.* (Performance|Balanced|Battery)$|nvidia-smi -pm' "$d/falso/chamadas.log")" "0 mudou 0 [] 0 0"
done

d="$(maquina furada-pelo-timer)"; com_acer "$d" 1; mkdir -p "$d/sys/module/acer_wmi"; bateria "$d" 80 "Not charging"
roda "$d" aplicar > "$T/a1.txt" 2>&1
touch -d '2000-01-01' "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode"
roda "$d" aplicar > "$T/a2.txt" 2>&1
bateria "$d" 83 Charging; echo 1500000 > "$d/sys/class/power_supply/BAT1/current_now"
roda "$d" aplicar > "$T/a3.txt" 2>&1
igual "trava que fura com a tomada parada (o udev não dispara): a 1ª passada do timer depois de a carga subir com corrente entrando rearma, mesmo com a plataforma trocada na passada de antes" \
  "$(grep -c 'plataforma em balanced-performance' "$T/a1.txt") [$(cat "$T/a2.txt")] $(grep -c 'trava de 80% furada, rearmada' "$T/a3.txt") $([ "$(stat -c %Y "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode")" -gt 1000000000 ] && echo reescrita) $(cat "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode")" \
  "1 [] 1 reescrita 1"
confere "o timer volta de dez em dez minutos depois de cada passada, também sem troca de tomada" 'grep -qx "OnUnitInactiveSec=10min" "$RAIZ/dados/ponte/meowsystem-energia.timer"'

printf '\n11. o gatilho de boot e a volta da suspensão\n'
SERVICO="$RAIZ/dados/ponte/meowsystem-energia.service"; TIMER="$RAIZ/dados/ponte/meowsystem-energia.timer"
confere "a unidade é oneshot e roda o aplicar do energia.sh instalado, com um ExecStart só e sem ambiente de fora" \
  'grep -qx "Type=oneshot" "$SERVICO" && [ "$(grep -c "^ExecStart" "$SERVICO")" = 1 ] && grep -qx "ExecStart=/usr/local/lib/meowsystem/energia.sh aplicar" "$SERVICO" && ! grep -qE "^(Environment|EnvironmentFile|ExecStartPre|ExecStartPost)=|%" "$SERVICO"'
confere "ela entra no boot (multi-user) e na volta de todos os modos de suspensão, depois deles e do NetworkManager" \
  'for alvo in multi-user.target suspend.target hibernate.target hybrid-sleep.target suspend-then-hibernate.target; do grep -E "^WantedBy=" "$SERVICO" | grep -qw "$alvo" || exit 1; done && for alvo in suspend.target hibernate.target hybrid-sleep.target suspend-then-hibernate.target NetworkManager.service; do grep -E "^After=" "$SERVICO" | grep -qw "$alvo" || exit 1; done'
confere "o timer repete a cada 10 minutos depois da última rodada, para o perfil escolhido no applet chegar à plataforma" \
  'grep -qx "OnBootSec=10min" "$TIMER" && grep -qx "OnUnitInactiveSec=10min" "$TIMER" && grep -qx "WantedBy=timers.target" "$TIMER"'
confere "o install habilita a unidade e o timer, e o doctor da ponte confere os dois arquivos" \
  'grep -q "systemctl enable meowsystem-energia.service" "$RAIZ/install.sh" && grep -q "systemctl enable --now meowsystem-energia.timer" "$RAIZ/install.sh"'

sinal() { printf 'signal time=1.0 sender=:1.14 -> destination=(null destination) serial=9 path=/com/system76/PowerDaemon; interface=com.system76.PowerDaemon; member=%s\n   string "Battery"\n' "${2:-PowerProfileSwitch}" >> "$1/falso/sinais"; }
pausa() { echo "pausa $2" >> "$1/falso/sinais"; }
vigia() { local d="$1"; MEOW_VIGIA_PAUSA="${2:-0.2}"; env -i PATH="$d/bin" FALSO="$d/falso" FALSO_UID="${FALSO_UID:-0}" MEOW_ENERGIA_SYS="$d/sys" \
  MEOW_ENERGIA_NM_RAIZ="$d/nm" MEOW_ENERGIA_CONF="$d/meow.conf" MEOW_ENERGIA_REARME="$d/falso/rearme" MEOW_ENERGIA_LOCK="$d/falso/lock" \
  MEOW_ENERGIA_VAR="$d/var" MEOW_ENERGIA_BOOT="$d/boot" MEOW_ENERGIA_VIGIA_PAUSA="$MEOW_VIGIA_PAUSA" MEOW_ENERGIA_CPUINFO="$d/cpuinfo" MEOW_ENERGIA_TURBO_LACO="$d/falso/laco" "$BASH" "$ENERGIA" vigiar; }
passadas() { grep -cx 'system76-power profile' "$1/falso/chamadas.log"; }
VIGIA="$RAIZ/dados/ponte/meowsystem-energia-vigia.service"

d="$(maquina vigia-applet)"; com "$d" dbus-monitor
roda "$d" aplicar > /dev/null 2>&1; s76 "$d" Battery; : > "$d/falso/chamadas.log"
printf 'signal time=0.5 sender=org.freedesktop.DBus -> destination=:1.99 serial=2 path=/org/freedesktop/DBus; interface=org.freedesktop.DBus; member=NameAcquired\n' > "$d/falso/sinais"
sinal "$d"
vigia "$d" > "$T/v.txt" 2>&1; rc=$?
igual "vigia: a troca no applet (sinal PowerProfileSwitch) roda o aplicar na hora, pela mesma regra: a escolha fica e a plataforma a segue" \
  "$(cat "$T/v.txt" | tr '\n' '|') $(cat "$d/sys/firmware/acpi/platform_profile") $(grep -c '^escolha_tomada=economia' "$d/var/energia-perfil")" \
  "perfil: a escolha do applet (economia, na tomada) fica guardada|perfil: governor powersave em 2 núcleos|perfil: plataforma em low-power (era performance)| low-power 1"
igual "vigia: escuta só o sinal do system76-power, e sai rc 1 quando o monitor cai (o systemd o sobe de novo)" \
  "$rc $(grep -c "dbus-monitor --system type='signal',interface='com.system76.PowerDaemon',member='PowerProfileSwitch'" "$d/falso/chamadas.log")" "1 1"

d="$(maquina vigia-rajada)"; com "$d" dbus-monitor; roda "$d" aplicar > /dev/null 2>&1; : > "$d/falso/chamadas.log"
: > "$d/falso/sinais"; for _ in 1 2 3 4 5; do sinal "$d"; done
vigia "$d" > /dev/null 2>&1
igual "vigia: cinco sinais de uma vez (o Meow trocando o perfil também emite) viram uma passada só" "$(passadas "$d")" "1"

d="$(maquina vigia-teto)"; com "$d" dbus-monitor; roda "$d" aplicar > /dev/null 2>&1; : > "$d/falso/chamadas.log"
: > "$d/falso/sinais"; for _ in 1 2 3 4 5 6 7 8 9 10; do sinal "$d"; pausa "$d" 0.15; done
vigia "$d" 0.05 > /dev/null 2>&1
igual "vigia: o teto anti-rajada, seis passadas por minuto; o resto fica para o timer" "$(passadas "$d")" "6"

d="$(maquina vigia-outro-sinal)"; com "$d" dbus-monitor; : > "$d/falso/sinais"; sinal "$d" HotPlugDetect
vigia "$d" > /dev/null 2>&1
igual "vigia: outro sinal do daemon (HotPlugDetect) não roda nada" "$(passadas "$d")" "0"

d="$(maquina vigia-sem-daemon)"; rm "$d/bin/system76-power"; com "$d" dbus-monitor
vigia "$d" > /dev/null 2>&1; rc=$?
igual "vigia: sem o system76-power não há o que escutar, sai 0 (o systemd não insiste)" "$rc $(grep -c '^dbus-monitor' "$d/falso/chamadas.log")" "0 0"
d="$(maquina vigia-sem-root)"; com "$d" dbus-monitor
saida="$(FALSO_UID=1000 vigia "$d" 2>&1)"; rc=$?
igual "vigia: sem root recusa e não escuta" "$rc $(grep -c 'precisa de root' <<< "$saida") $(grep -c '^dbus-monitor' "$d/falso/chamadas.log")" "1 1 0"

confere "a unidade do vigia roda o vigiar do energia.sh instalado, sobe de novo só se cair, entra no boot e tem um ExecStart só" \
  'grep -qx "Type=simple" "$VIGIA" && [ "$(grep -c "^ExecStart" "$VIGIA")" = 1 ] && grep -qx "ExecStart=/usr/local/lib/meowsystem/energia.sh vigiar" "$VIGIA" && grep -qx "Restart=on-failure" "$VIGIA" && grep -qx "WantedBy=multi-user.target" "$VIGIA" && ! grep -qE "^(Environment|EnvironmentFile|ExecStartPre|ExecStartPost)=|%" "$VIGIA"'
confere "o install instala e liga o vigia; o desinstalador e o PONTE_ROOT=nao o desligam e tiram" \
  'grep -q "systemctl enable --now meowsystem-energia-vigia.service" "$RAIZ/install.sh" && grep -q "meowsystem-energia-vigia.service" "$RAIZ/scripts/lib/desinstalar.sh" && sed -n "/^etapa_ponte_root()/,/^}/p" "$RAIZ/install.sh" | grep -q "disable --now meowsystem-energia.timer meowsystem-energia.service meowsystem-energia-vigia.service"'

printf '\n12. o Acer: nada fora dele, o resto sozinho\n'
SIS2="$T/sis2"; BASE2="$SIS2/usr/local/lib/meowsystem"; FP="$T/falso-acer"
mkdir -p "$BASE2/acer" "$FP"
cp "$RAIZ"/dados/acer-wmi-battery/{acer-wmi-battery.c,Makefile,LICENSE,dkms.conf} "$BASE2/acer/"
printf '#!/bin/bash\n[ "$1" = trava ] && echo "${TRAVA_FALSA:-80}"\n' > "$BASE2/energia.sh"; chmod +x "$BASE2/energia.sh"
cat > "$FP/dkms" <<FIM
#!/bin/bash
echo "dkms \$*" >> "$SIS2/dkms.log"
case "\$1" in
  status)
    [ -e "$SIS2/dkms-instalado" ] && [[ "\$*" == *" -k "* ]] && echo "acer-wmi-battery/0.1.9f90d75, \$(uname -r), x86_64: installed"
    [ -e "$SIS2/dkms-registrado" ] && [[ "\$*" != *" -k "* ]] && echo "acer-wmi-battery/0.1.9f90d75: added"
    exit 0 ;;
  add) : > "$SIS2/dkms-registrado" ;;
  install) [ -e "$SIS2/dkms-nao-compila" ] && exit 10; : > "$SIS2/dkms-instalado" ;;
  remove) rm -f "$SIS2/dkms-registrado" "$SIS2/dkms-instalado" ;;
esac
exit 0
FIM
printf '#!/bin/bash\necho "modprobe $*" >> "%s/dkms.log"\n' "$SIS2" > "$FP/modprobe"
printf '#!/bin/bash\n[ -e "%s/modinfo-predator" ] && echo "predator_v4:Enable features (bool)"\nexit 0\n' "$SIS2" > "$FP/modinfo"
printf '#!/bin/bash\necho "logger $*" >> "%s/logger.log"\n' "$SIS2" > "$FP/logger"
chmod +x "$FP"/*
PONTE2="$T/ponte-acer.sh"
sed -e "s#^export PATH=.*#export PATH=\"$FP:/usr/bin:/bin\"#" -e 's/ -o root -g root//g' \
    -e "s#/usr/local/lib/meowsystem#$BASE2#g" -e "s#/etc/modprobe.d#$SIS2/etc/modprobe.d#g" \
    -e "s#/etc/modules-load.d#$SIS2/etc/modules-load.d#g" -e "s#/usr/src#$SIS2/usr/src#g" \
    -e "s#/sys/bus/wmi/devices#$SIS2/sys/bus/wmi/devices#g" -e "s#/sys/bus/wmi/drivers#$SIS2/sys/bus/wmi/drivers#g" \
    -e "s#/sys/class/dmi/id#$SIS2/sys/class/dmi/id#g" -e "s#/sys/class/power_supply#$SIS2/sys/class/power_supply#g" \
    -e "s#^SYS_MODULOS=/sys/module#SYS_MODULOS=$SIS2/sys/module#" -e "s#^MODULOS=/lib/modules#MODULOS=$SIS2/lib/modules#" "$PONTE_FONTE" > "$PONTE2"
acer_zera() {
  rm -rf "$SIS2/etc" "$SIS2/sys" "$SIS2/usr/src" "$SIS2/lib" "$SIS2"/dkms-* "$SIS2/dkms.log" "$SIS2/modinfo-predator" "$BASE2/acer/instalado-pelo-meow"
  mkdir -p "$SIS2/etc/modprobe.d" "$SIS2/etc/modules-load.d" "$SIS2/usr/src" "$SIS2/sys/bus/wmi/devices" "$SIS2/sys/class/dmi/id" "$SIS2/sys/class/power_supply/BAT0" \
           "$SIS2/sys/module/acer_wmi/parameters" "$SIS2/lib/modules/$(uname -r)/build"
  echo N > "$SIS2/sys/module/acer_wmi/parameters/predator_v4"
  : > "$SIS2/dkms.log"
  cp "$RAIZ"/dados/acer-wmi-battery/{acer-wmi-battery.c,Makefile,LICENSE,dkms.conf} "$BASE2/acer/"
  echo "${1:-Acer}" > "$SIS2/sys/class/dmi/id/sys_vendor"
}
GUID_J=7A4DDFE7-5B5D-40B4-8595-4408E0CC7F56; GUID_B=79772EC5-04B1-4BFD-843C-61E7F77B6CC9
acer_ponte() { env -i PATH="$FP:/usr/bin:/bin" TRAVA_FALSA="${TRAVA_FALSA:-80}" "$BASH" "$PONTE2" acer-instalar 2>&1; }
acer_ls() { (cd "$SIS2/etc" && find modprobe.d modules-load.d -type f | sort | tr '\n' ' ' | sed 's/ $//'); }
acer_gestos() { grep -cE '^dkms (add|install)|^modprobe' "$SIS2/dkms.log"; }

acer_zera ASUSTeK; : > "$SIS2/sys/bus/wmi/devices/$GUID_J"; : > "$SIS2/sys/bus/wmi/devices/$GUID_B"
saida="$(acer_ponte)"; rc=$?
igual "fora do Acer (o fabricante vem do DMI), mesmo com as interfaces WMI, nada se escreve nem se chama" "$rc [$saida] [$(acer_ls)] $(acer_gestos)" "0 [] [] 0"

acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_J"
saida="$(acer_ponte)"; rc=$?
igual "Acer com a interface de jogo: escreve a opção do módulo, só ela, e não chama o dkms" \
  "$rc $(cat "$SIS2/etc/modprobe.d/meowsystem-acer-wmi.conf") $(acer_ls) $(acer_gestos)" "0 options acer_wmi predator_v4=1 modprobe.d/meowsystem-acer-wmi.conf 0"
saida="$(acer_ponte)"; rc=$?
igual "a 2ª passada é vazia" "$rc [$saida]" "0 []"
igual "a anotação do acer-instalar vai para o logger falso do teste, nunca para o journal da máquina" "$(grep -c 'logger -t meowsystem-ponte -p auth.notice -- acer-instalar' "$SIS2/logger.log" 2>/dev/null)" "2"
echo "options acer_wmi predator_v4=0" > "$SIS2/etc/modprobe.d/meowsystem-acer-wmi.conf"
acer_ponte > /dev/null
igual "a linha torta no arquivo do Meow é corrigida" "$(cat "$SIS2/etc/modprobe.d/meowsystem-acer-wmi.conf")" "options acer_wmi predator_v4=1"

acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_J"; rm "$SIS2/sys/module/acer_wmi/parameters/predator_v4"
saida="$(acer_ponte)"; rc=$?
igual "Acer com a interface de jogo, mas o acer_wmi deste kernel sem o parâmetro predator_v4 (nem no sysfs, nem no modinfo): a linha não entra" "$rc [$saida] [$(acer_ls)]" "0 [] []"
: > "$SIS2/modinfo-predator"
acer_ponte > /dev/null
igual "o acer_wmi ainda não carregado, mas o modinfo diz que o parâmetro existe: a linha entra" "$(acer_ls)" "modprobe.d/meowsystem-acer-wmi.conf"

acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_B"; rm -rf "$SIS2/lib/modules"
saida="$(acer_ponte)"; rc=$?
igual "sem os cabeçalhos do kernel: rc 3 (a etapa pula), o dkms nem registra e nada se escreve" \
  "$rc $(grep -c 'cabeçalhos do kernel' <<< "$saida") $(grep -cE '^dkms (add|install)' "$SIS2/dkms.log") [$(acer_ls)] $([ -e "$BASE2/acer/instalado-pelo-meow" ] && echo marcou || echo nao)" "3 1 0 [] nao"

acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_B"; : > "$SIS2/dkms-nao-compila"
saida="$(acer_ponte)"; rc=$?
igual "o módulo que não compila: rc 2, o registro do Meow é desfeito (dkms remove), sem fonte em /usr/src, sem marca e sem modules-load; o acer_wmi não é tocado" \
  "$rc $(grep -c '^dkms remove -m acer-wmi-battery -v 0.1.9f90d75 --all' "$SIS2/dkms.log") $([ -e "$SIS2/usr/src/acer-wmi-battery-0.1.9f90d75" ] && echo fonte || echo semfonte) $([ -e "$BASE2/acer/instalado-pelo-meow" ] && echo marcou || echo nao) [$(acer_ls)] $(grep -c 'acer_wmi' "$SIS2/dkms.log")" \
  "2 1 semfonte nao [] 0"
acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_B"; : > "$SIS2/dkms-registrado"; : > "$SIS2/dkms-nao-compila"
acer_ponte > /dev/null
igual "o registro que não foi o Meow que fez (o Ritual) não é desfeito quando a compilação falha" "$(grep -c '^dkms remove' "$SIS2/dkms.log")" "0"

acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_B"
saida="$(acer_ponte)"; rc=$?
igual "Acer com a interface da bateria e sem o limite do kernel: registra, compila, carrega, e a opção de carga" \
  "$rc $(grep -c 'dkms add -m acer-wmi-battery -v 0.1.9f90d75' "$SIS2/dkms.log") $(grep -c 'dkms install -m acer-wmi-battery -v 0.1.9f90d75' "$SIS2/dkms.log") $(grep -c '^modprobe acer-wmi-battery' "$SIS2/dkms.log") $(acer_ls) $(cat "$SIS2/etc/modprobe.d/meowsystem-acer-wmi-battery.conf") $(cat "$SIS2/etc/modules-load.d/meowsystem-acer-wmi-battery.conf")" \
  "0 1 1 1 modprobe.d/meowsystem-acer-wmi-battery.conf modules-load.d/meowsystem-acer-wmi-battery.conf options acer-wmi-battery enable_health_mode=1 acer-wmi-battery"
confere "a fonte vai para /usr/src na versão pinada, e a marca diz que foi o Meow" \
  'for f in acer-wmi-battery.c Makefile LICENSE dkms.conf; do cmp -s "$RAIZ/dados/acer-wmi-battery/$f" "$SIS2/usr/src/acer-wmi-battery-0.1.9f90d75/$f" || exit 1; done && [ -e "$BASE2/acer/instalado-pelo-meow" ]'
: > "$SIS2/dkms.log"; mkdir -p "$SIS2/sys/bus/wmi/drivers/acer-wmi-battery"
saida="$(acer_ponte)"; rc=$?
igual "a 2ª passada não registra, não compila, não carrega e não diz nada" "$rc [$saida] $(acer_gestos)" "0 [] 0"

acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_B"; echo 80 > "$SIS2/sys/class/power_supply/BAT0/charge_control_end_threshold"
saida="$(acer_ponte)"; rc=$?
igual "Acer cujo kernel já tem o limite de carga: o módulo de fora não entra" "$rc [$saida] [$(acer_ls)] $(acer_gestos)" "0 [] [] 0"

acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_B"; printf 'x' >> "$BASE2/acer/acer-wmi-battery.c"
saida="$(acer_ponte)"; rc=$?
igual "fonte do módulo que não bate com o sha256 de dentro da ponte: recusa (rc 4) e não chama o dkms" "$rc $(grep -c 'não confere com o sha256' <<< "$saida") $(acer_gestos) [$(acer_ls)]" "4 1 0 []"

acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_B"; rm "$BASE2/acer/Makefile"
saida="$(acer_ponte)"; rc=$?
igual "fonte incompleta: rc 3, manda o Instalar tudo" "$rc $(grep -c 'Instalar tudo' <<< "$saida")" "3 1"

acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_B"; rm "$FP/dkms"
saida="$(acer_ponte)"; rc=$?
igual "sem o dkms: rc 3 e nenhum arquivo escrito" "$rc $(grep -c 'dkms' <<< "$saida") [$(acer_ls)]" "3 1 []"
cat > "$FP/dkms" <<FIM
#!/bin/bash
echo "dkms \$*" >> "$SIS2/dkms.log"
case "\$1" in
  status)
    [ -e "$SIS2/dkms-instalado" ] && [[ "\$*" == *" -k "* ]] && echo "acer-wmi-battery/0.1.9f90d75, \$(uname -r), x86_64: installed"
    [ -e "$SIS2/dkms-registrado" ] && [[ "\$*" != *" -k "* ]] && echo "acer-wmi-battery/0.1.9f90d75: added"
    exit 0 ;;
  add) : > "$SIS2/dkms-registrado" ;;
  install) [ -e "$SIS2/dkms-nao-compila" ] && exit 10; : > "$SIS2/dkms-instalado" ;;
  remove) rm -f "$SIS2/dkms-registrado" "$SIS2/dkms-instalado" ;;
esac
exit 0
FIM
chmod +x "$FP/dkms"

for trava in nao 100; do
  acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_B"
  TRAVA_FALSA="$trava" acer_ponte > /dev/null
  igual "ENERGIA_TRAVA=$trava: o módulo entra, mas a opção que liga a trava no carregamento não" "$(acer_ls)" "modules-load.d/meowsystem-acer-wmi-battery.conf"
done

acer_zera; : > "$SIS2/sys/bus/wmi/devices/$GUID_B"; : > "$SIS2/dkms-registrado"; : > "$SIS2/dkms-instalado"
acer_ponte > /dev/null
igual "módulo que o Ritual já deixou registrado e compilado: o Meow não registra nem compila de novo, e não marca como dele" \
  "$(grep -cE '^dkms (add|install)' "$SIS2/dkms.log") $([ -e "$BASE2/acer/instalado-pelo-meow" ] && echo marcou || echo nao)" "0 nao"

saida="$(env -i PATH="$FP:/usr/bin:/bin" "$BASH" "$PONTE2" acer-instalar estado 2>&1)"; rc=$?
igual "com argumento a ponte recusa" "$rc $(grep -c 'não aceita argumento' <<< "$saida")" "2 1"
regra="$(SUDO_USER=fulano bash "$PONTE_FONTE" regra-sudo)"
confere "a regra do sudo libera o verbo acer-instalar, sem curinga" 'grep -qF "ponte_root.sh acer-instalar," <<< "$regra" && ! grep -vE "^\s*#" <<< "$regra" | grep -q "\*"'
confere "as somas de dentro da ponte são as dos arquivos do repositório" \
  'while read -r soma nome; do [ "$(sha256sum < "$RAIZ/dados/acer-wmi-battery/$nome" | cut -d" " -f1)" = "$soma" ] || exit 1; done < <(sed -n "/^ACER_SOMAS=/,/\"\$/p" "$PONTE_FONTE" | sed "s/^ACER_SOMAS=\"//; s/\"\$//")'
confere "a versão do DKMS é o commit pinado e a procedência o cita" \
  'grep -q "^ACER_VERSAO=0.1.9f90d75" "$PONTE_FONTE" && grep -q "^commit: 9f90d75cc9237aeed7964622d10dbdf4d2c7b518" "$RAIZ/dados/acer-wmi-battery/PROCEDENCIA" && grep -q "0.1.9f90d75" "$RAIZ/dados/acer-wmi-battery/dkms.conf"'
confere "o fabricante é lido do DMI e as interfaces são GUIDs do WMI: nenhum nome de modelo na ponte do Acer" \
  '! sed -n "/^acer_da_casa/,/^verbo=/p" "$PONTE_FONTE" | grep -niE "nitro|predator [a-z]|ANV|AN5|AN7|swift|aspire|helios"'

printf '\n12b. a porta do Acer para o pwm: o force_caps só entra com a máscara conferida\n'
printf '#!/bin/bash\ncase "$1" in trava) echo "${TRAVA_FALSA:-80}" ;; acer-pwm) echo "${MASCARA_FALSA:-}" ;; esac\n' > "$BASE2/energia.sh"; chmod +x "$BASE2/energia.sh"
printf '#!/bin/bash\n[ -e "%s/modinfo-predator" ] && echo "predator_v4:Enable features (bool)"\n[ -e "%s/modinfo-caps" ] && echo "force_caps:Force capabilities (int)"\nexit 0\n' "$SIS2" "$SIS2" > "$FP/modinfo"
ACER_LINHA="$SIS2/etc/modprobe.d/meowsystem-acer-wmi.conf"
acer_mascara() { env -i PATH="$FP:/usr/bin:/bin" MASCARA_FALSA="$1" "$BASH" "$PONTE2" acer-instalar 2>&1; }
acer_com_caps() { acer_zera; rm -f "$SIS2/modinfo-caps"; : > "$SIS2/sys/bus/wmi/devices/$GUID_J"; echo -1 > "$SIS2/sys/module/acer_wmi/parameters/force_caps"; }
acer_com_caps
saida="$(acer_mascara "")"; rc=$?
igual "chave nao (o energia.sh não devolve máscara): a ponte escreve a linha de hoje" "$rc $(cat "$ACER_LINHA") $(acer_gestos)" "0 options acer_wmi predator_v4=1 0"
saida="$(acer_mascara 0x1c26)"; rc=$?
igual "máscara válida: a ponte escreve a linha com force_caps, diz que mudou, e não recarrega módulo nenhum" \
  "$rc $(cat "$ACER_LINHA") $(grep -c '^mudou: ' <<< "$saida") $(acer_gestos) $(acer_ls)" "0 options acer_wmi predator_v4=1 force_caps=0x1c26 1 0 modprobe.d/meowsystem-acer-wmi.conf"
saida="$(acer_mascara 0x1c26)"; rc=$?
igual "a 2ª passada com a mesma máscara é vazia" "$rc [$saida]" "0 []"
acer_mascara "" > /dev/null
igual "a chave volta a nao: a linha de hoje volta ao arquivo" "$(cat "$ACER_LINHA")" "options acer_wmi predator_v4=1"
for ruim in 0x0c26 0x1826 0x1426 0x1c2600 0x101c26 7206 1c26 '0x1c26;id' '$(id)' '0x1c26 predator_v4=0'; do
  acer_com_caps; saida="$(acer_mascara "$ruim")"; rc=$?
  igual "máscara que a ponte recusa de novo lá dentro ($ruim): linha de hoje e nada chamado" "$rc $(cat "$ACER_LINHA") $(acer_gestos)" "0 options acer_wmi predator_v4=1 0"
done
acer_com_caps; rm "$SIS2/sys/module/acer_wmi/parameters/force_caps"; : > "$SIS2/modinfo-caps"; acer_mascara 0x1c26 > /dev/null
igual "módulo carregado sem o parâmetro force_caps (o modinfo do disco não conta com ele no ar): linha de hoje e nada chamado" "$(cat "$ACER_LINHA") $(acer_gestos)" "options acer_wmi predator_v4=1 0"
acer_com_caps; rm -rf "$SIS2/sys/module/acer_wmi"; : > "$SIS2/modinfo-predator"; acer_mascara 0x1c26 > /dev/null
igual "módulo ainda não carregado e o modinfo sem force_caps: linha de hoje" "$(cat "$ACER_LINHA")" "options acer_wmi predator_v4=1"
: > "$SIS2/modinfo-caps"; acer_mascara 0x1c26 > /dev/null
igual "módulo ainda não carregado e o modinfo com force_caps: a linha com a máscara entra, para o boot seguinte" "$(cat "$ACER_LINHA") $(acer_gestos)" "options acer_wmi predator_v4=1 force_caps=0x1c26 0"
rm -f "$SIS2/modinfo-caps"

printf '\n13. o estado do Acer e a etapa\n'
d="$(nova acer-estado)"; com "$d" id
mkdir -p "$d/sys/class/dmi/id" "$d/sys/bus/wmi/devices" "$d/nm/etc/modprobe.d"
echo Acer > "$d/sys/class/dmi/id/sys_vendor"; : > "$d/sys/bus/wmi/devices/$GUID_J"; : > "$d/sys/bus/wmi/devices/$GUID_B"
tomada "$d" 1; bateria "$d" 80 "Not charging"
mkdir -p "$d/sys/module/acer_wmi/parameters"; echo N > "$d/sys/module/acer_wmi/parameters/predator_v4"
igual "Acer sem a opção e sem o módulo: o estado diz as duas faltas" "$(roda "$d" estado | grep '^acer' | tr '\n' ' ')" "acer_opcao=falta acer_modulo=falta "
echo "options acer_wmi predator_v4=1" > "$d/nm/etc/modprobe.d/meowsystem-acer-wmi.conf"; mkdir -p "$d/sys/bus/wmi/drivers/acer-wmi-battery"; echo 1 > "$d/sys/bus/wmi/drivers/acer-wmi-battery/health_mode"
igual "com a opção escrita e o módulo carregado: sem falta" "[$(roda "$d" estado | grep '^acer')]" "[]"
rm "$d/nm/etc/modprobe.d/meowsystem-acer-wmi.conf"; rm "$d/sys/module/acer_wmi/parameters/predator_v4"
igual "Acer cujo acer_wmi não tem o parâmetro predator_v4: a opção não é cobrada" "[$(roda "$d" estado | grep '^acer')]" "[]"
echo N > "$d/sys/module/acer_wmi/parameters/predator_v4"; echo ASUSTeK > "$d/sys/class/dmi/id/sys_vendor"
igual "fora do Acer não há falta nenhuma" "[$(roda "$d" estado | grep '^acer')]" "[]"

estado_falso "acer_opcao=falta"; rm -f "$T/aplicou" "$T/acerinstalou"
ACAO_ETAPA=conferir etapa; rc=$?
igual "acer_opcao=falta: o conferir acusa e não chama a ponte" "$rc $(grep -c 'perfil da placa do Acer' "$T/saida") $([ -e "$T/acerinstalou" ] && echo chamou || echo nao)" "1 1 nao"
ACAO_ETAPA=aplicar etapa; rc=$?
igual "o aplicar roda a energia e depois pede à ponte as peças do Acer" "$rc $([ -e "$T/aplicou" ] && echo energia) $([ -e "$T/acerinstalou" ] && echo acer)" "1 energia acer"
rm -f "$T/aplicou" "$T/acerinstalou"
ACAO_ETAPA=aplicar etapa ENERGIA_ACER=nao; rc=$?
igual "ENERGIA_ACER=nao: o Acer não é cobrado nem chamado" "$rc $([ -e "$T/acerinstalou" ] && echo chamou || echo nao)" "0 nao"
estado_falso "acer_modulo=falta"; rm -f "$T/acerinstalou"
ACER_RC=3 ACAO_ETAPA=aplicar etapa; rc=$?
igual "o dkms que falta (rc 3 da ponte) deixa a etapa quieta, rc 3" "$rc $(grep -c 'dkms' "$T/saida")" "3 1"
estado_falso "perfil_solto=sim"; rm -f "$T/aplicou"
ACAO_ETAPA=conferir etapa; rc=$?
igual "perfil_solto=sim: o doctor acusa o perfil" "$rc $(grep -c 'perfil de energia' "$T/saida")" "1 1"
confere "as chaves novas estão no exemplo, no chave-etapa e na página, com o padrão de fábrica" \
  'for par in "ENERGIA_PERFIL_TOMADA:desempenho" "ENERGIA_PERFIL_BATERIA:equilibrado" "ENERGIA_GPU_PERSISTENTE:sim" "ENERGIA_ACER:sim"; do k="${par%%:*}"; v="${par##*:}"; grep -qE "^$k=\"$v\" +# " "$RAIZ/meow.conf.exemplo" && grep -qP "^$k\tenergia\tsim$" "$RAIZ/dados/contratos/chave-etapa.tsv" && grep -q "c: \"$k\", r: \"$(grep -B3 "^$k=" "$RAIZ/meow.conf.exemplo" | sed -n "s/^# @ //p")\"" "$RAIZ/scripts/app/pagina/lugares.js" || exit 1; done'

printf '\n14. as ventoinhas: cada perfil com a sua curva, onde há NBFC\n'
com_nbfc() {
  local d="$1"
  com "$d" nbfc systemctl; ln -s "$(command -v python3)" "$d/bin/python3"
  mkdir -p "$d/nm/etc/nbfc" "$d/nm/usr/share/nbfc/configs" "$d/nm/var/lib/nbfc/configs"
  printf '{"SelectedConfigId": "Note X"}\n' > "$d/nm/etc/nbfc/nbfc.json"
  cat > "$d/nm/usr/share/nbfc/configs/Note X.json" <<FIM
{"NotebookModel": "Note X", "CriticalTemperature": ${2:-88}, "FanConfigurations": [
 {"ReadRegister": 19, "WriteRegister": 55, "TemperatureThresholds": [{"UpThreshold": 0, "DownThreshold": 0, "FanSpeed": 60.0}, {"UpThreshold": 65, "DownThreshold": 57, "FanSpeed": 100.0}]},
 {"ReadRegister": 21, "WriteRegister": 58, "TemperatureThresholds": [{"UpThreshold": 0, "DownThreshold": 0, "FanSpeed": 60.0}]}],
 "RegisterWriteConfigurations": [{"Register": 34, "Value": 12}]}
FIM
  : > "$d/falso/nbfc-ativo"
}
escolhida() { sed -n 's/.*"SelectedConfigId": "\([^"]*\)".*/\1/p' "$1/nm/etc/nbfc/nbfc.json"; }
derivada() { echo "$1/nm/var/lib/nbfc/configs/Note X (Meow $2).json"; }
confere_curva() {
  python3 -I - "$1" "$2" <<'FIM'
import json, sys
base, nova = (json.load(open(a)) for a in sys.argv[1:])
for d in (base, nova):
    d["limiares"] = [f.pop("TemperatureThresholds") for f in d["FanConfigurations"]]
for l in nova.pop("limiares"):
    sobe = [t["UpThreshold"] for t in l]
    assert sobe[0] == 0 and sobe == sorted(set(sobe)) and l[-1]["FanSpeed"] == 100
    assert sobe[-1] < nova["CriticalTemperature"], sobe
    assert all(0 <= t["DownThreshold"] <= t["UpThreshold"] for t in l)
    assert [t["FanSpeed"] for t in l] == sorted(t["FanSpeed"] for t in l)
base.pop("limiares")
nova.pop("LegacyTemperatureThresholdsBehaviour")
nova.pop("CriticalTemperatureOffset")
assert base == nova
FIM
}
giro_no_nbfc() {
  python3 -I - "$@" <<'FIM'
import json, sys
config = json.load(open(sys.argv[1]))
legado = config.get("LegacyTemperatureThresholdsBehaviour", False)
limiares = sorted(config["FanConfigurations"][0]["TemperatureThresholds"], key=lambda t: t["UpThreshold"])
critica, folga = config["CriticalTemperature"], config.get("CriticalTemperatureOffset", 15)
i, giros, presa = 0, [], False
for temperatura in map(int, sys.argv[2:]):
    while i > 0 and temperatura <= limiares[i]["DownThreshold"]:
        i -= 1
    while i < len(limiares) - 1 and temperatura >= limiares[i + legado]["UpThreshold"]:
        i += 1
    presa = temperatura > critica or (presa and temperatura >= critica - folga)
    giros.append(f"{temperatura}:{100 if presa else limiares[i]['FanSpeed']:.0f}")
print(" ".join(giros))
FIM
}

d="$(maquina vento)"; com_nbfc "$d"; conf "$d" 'ENERGIA_CURVA_DESEMPENHO="original"'
roda "$d" aplicar >/dev/null 2>&1
igual "desempenho com a original escolhida fica com a curva da própria máquina, sem tocar no NBFC" "$(escolhida "$d") $(grep -c '^nbfc' "$d/falso/chamadas.log")" "Note X 0"
s76 "$d" Balanced; roda "$d" aplicar > "$T/v.txt" 2>&1
igual "equilibrado vai à moderada, e o serviço recomeça uma vez" "$(escolhida "$d") $(grep -c 'systemctl restart nbfc' "$d/falso/chamadas.log") $(grep -c 'ventoinha: curva moderada' "$T/v.txt")" "Note X (Meow moderada) 1 1"
roda "$d" aplicar >/dev/null 2>&1
igual "a segunda passada não mexe na ventoinha" "$(grep -c 'systemctl restart nbfc' "$d/falso/chamadas.log")" 1
confere "a moderada só troca os limiares: 100% abaixo da temperatura crítica, registradores intactos" 'confere_curva "$d/nm/usr/share/nbfc/configs/Note X.json" "$(derivada "$d" moderada)"'
igual "o NBFC gira a moderada como ela foi desenhada, subindo e descendo" "$(giro_no_nbfc "$(derivada "$d" moderada)" 50 55 64 65 74 75 82 70 58 47)" \
  "50:35 55:50 64:50 65:70 74:70 75:85 82:100 70:85 58:50 47:35"
s76 "$d" Battery; roda "$d" aplicar >/dev/null 2>&1
igual "economia vai à silenciosa" "$(escolhida "$d")" "Note X (Meow silenciosa)"
confere "a silenciosa também chega a 100% antes da temperatura crítica" 'confere_curva "$d/nm/usr/share/nbfc/configs/Note X.json" "$(derivada "$d" silenciosa)"'
igual "e a silenciosa também, sem pular um degrau acima" "$(giro_no_nbfc "$(derivada "$d" silenciosa)" 59 60 69 70 78 84 75 51)" \
  "59:20 60:35 69:35 70:55 78:75 84:100 75:75 51:20"
igual "depois de um pico acima da crítica, o giro volta à curva em vez de ficar preso em 100% até 73 °C" \
  "$(giro_no_nbfc "$(derivada "$d" silenciosa)" 79 90 85 80 76 74 70)" "79:75 90:100 85:100 80:100 76:75 74:75 70:55"
igual "o estado diz a curva no ar e a de cada perfil" "$(roda "$d" estado | grep -E '^ventoinha|^perfil_solto' | tr '\n' ' ')" \
  "perfil_solto=nao ventoinha=silenciosa ventoinha_desempenho=original ventoinha_equilibrado=moderada ventoinha_economia=silenciosa "
conf "$d" 'ENERGIA_CURVA_DESEMPENHO="original"' 'ENERGIA_CURVA_ECONOMIA="moderada"'
igual "a chave mudou: o estado acusa o solto sem escrever" "$(roda "$d" estado | grep -c 'perfil_solto=sim') $(escolhida "$d")" "1 Note X (Meow silenciosa)"
roda "$d" aplicar >/dev/null 2>&1
igual "e o aplicar leva a curva escolhida" "$(escolhida "$d")" "Note X (Meow moderada)"
conf "$d" 'ENERGIA_CURVA_DESEMPENHO="original"' 'ENERGIA_CURVA_ECONOMIA="turbo"'; roda "$d" aplicar >/dev/null 2>&1
igual "valor desconhecido vale o padrão do perfil" "$(escolhida "$d")" "Note X (Meow silenciosa)"
s76 "$d" Performance; roda "$d" aplicar >/dev/null 2>&1
igual "de volta ao desempenho, a config da máquina volta" "$(escolhida "$d")" "Note X"
sed -i 's/"Value": 12/"Value": 13/' "$d/nm/usr/share/nbfc/configs/Note X.json"; s76 "$d" Battery; roda "$d" aplicar >/dev/null 2>&1
confere "a config da máquina mudou: a derivada é refeita dela" 'grep -q "\"Value\": 13" "$(derivada "$d" silenciosa)"'
roda "$d" ventoinha-original >/dev/null 2>&1
igual "o desinstalar devolve a config da máquina e tira as derivadas" "$(escolhida "$d") $(find "$d/nm/var/lib/nbfc/configs" -name '*Meow*' | grep -c .)" "Note X 0"

d="$(maquina vento-frio)"; com_nbfc "$d" 72; conf "$d" 'ENERGIA_PERFIL_TOMADA="economia"'
roda "$d" aplicar >/dev/null 2>&1
confere "crítica baixa (72): a silenciosa desce junto" '[ "$(escolhida "$d")" = "Note X (Meow silenciosa)" ] && confere_curva "$d/nm/usr/share/nbfc/configs/Note X.json" "$(derivada "$d" silenciosa)"'

d="$(maquina vento-recusa)"; com_nbfc "$d"; conf "$d" 'ENERGIA_PERFIL_TOMADA="economia"'; : > "$d/falso/nbfc-recusa"
roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "o NBFC não subiu com a nossa: volta à da máquina, no ar, e o aplicar acusa" "$rc $(escolhida "$d") $([ -e "$d/falso/nbfc-ativo" ] && echo no-ar) $(grep -c 'FALHOU ventoinha' "$T/v.txt")" "1 Note X no-ar 1"

d="$(maquina vento-parado)"; com_nbfc "$d"; rm "$d/falso/nbfc-ativo"; conf "$d" 'ENERGIA_PERFIL_TOMADA="economia"'; roda "$d" aplicar >/dev/null 2>&1
igual "NBFC parado por quem usa: ninguém o liga nem o acusa" "$(escolhida "$d") $(roda "$d" estado | grep -c ventoinha)" "Note X 0"
d="$(maquina vento-sem)"
igual "sem NBFC o estado não fala de ventoinha" "$(roda "$d" estado | grep -c ventoinha)" 0
igual "nem dos pontos de curva nenhuma" "$(roda "$d" estado | grep -c '^curva_')" 0

limiares() {
  python3 -I - "$1" <<'FIM'
import json, sys
config = json.load(open(sys.argv[1]))
vistos = {" ".join("%g/%g/%g" % (t["UpThreshold"], t["DownThreshold"], t["FanSpeed"]) for t in f["TemperatureThresholds"]) for f in config["FanConfigurations"]}
print(vistos.pop() if len(vistos) == 1 else "cada ventoinha com um limiar: %s" % sorted(vistos))
FIM
}
mexeu() { grep -cE '^nbfc |^systemctl (restart|reset-failed)|^logger ' "$1/falso/chamadas.log"; }
BASE_X="nm/usr/share/nbfc/configs/Note X.json"

d="$(maquina vento-pontos)"; com_nbfc "$d"; conf "$d" 'ENERGIA_PERFIL_TOMADA="economia"'
roda "$d" aplicar >/dev/null 2>&1
igual "sem a chave, a silenciosa tem os limiares de sempre (a volta dela é 8 °C abaixo)" "$(limiares "$(derivada "$d" silenciosa)")" "0/0/20 60/52/35 70/62/55 78/70/75 84/76/100"
conf "$d" 'ENERGIA_PERFIL_TOMADA="equilibrado"'; roda "$d" aplicar >/dev/null 2>&1
igual "sem a chave, a moderada tem os limiares de sempre" "$(limiares "$(derivada "$d" moderada)")" "0/0/35 55/48/50 65/58/70 75/68/85 82/75/100"
cp "$(derivada "$d" moderada)" "$T/moderada-de-fabrica.json"
igual "sem as chaves, o estado mostra os pontos de fábrica das três curvas" "$(roda "$d" estado | grep '^curva_' | tr '\n' ' ')" \
  "curva_forte=45,50:60,60:80,70:90,78:100 curva_moderada=35,55:50,65:70,75:85,82:100 curva_silenciosa=20,60:35,70:55,78:75,84:100 "
conf "$d" 'ENERGIA_PERFIL_TOMADA="equilibrado"' 'ENERGIA_PONTOS_MODERADA="30, 050:40,60:60,70:80,84:100" # dela'
igual "a chave dos pontos mudou: o estado mostra os pontos normalizados e acusa o solto, sem escrever" \
  "$(roda "$d" estado | grep -E '^perfil_solto|^curva_moderada' | tr '\n' ' ')$(cmp -s "$(derivada "$d" moderada)" "$T/moderada-de-fabrica.json" && echo intacta)" \
  "perfil_solto=sim curva_moderada=30,50:40,60:60,70:80,84:100 intacta"
: > "$d/falso/chamadas.log"; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "com pontos próprios, a derivada traz exatamente esses limiares, a volta 7 °C abaixo, e o serviço recomeça uma vez" \
  "$rc $(limiares "$(derivada "$d" moderada)") $(grep -c 'systemctl restart nbfc' "$d/falso/chamadas.log") $(grep -c 'ventoinha: curva moderada' "$T/v.txt")" \
  "0 0/0/30 50/43/40 60/53/60 70/63/80 84/77/100 1 1"
confere "e os registradores da máquina seguem intactos" 'confere_curva "$d/$BASE_X" "$(derivada "$d" moderada)"'
igual "o NBFC gira os pontos dela como foram escritos" "$(giro_no_nbfc "$(derivada "$d" moderada)" 49 50 60 70 83 84 78 77 43)" \
  "49:30 50:40 60:60 70:80 83:80 84:100 78:100 77:80 43:30"
: > "$d/falso/chamadas.log"; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "a 2ª passada com pontos próprios não escreve nem imprime" "$rc [$(cat "$T/v.txt")] $(mexeu "$d")" "0 [] 0"
conf "$d" 'ENERGIA_PERFIL_TOMADA="equilibrado"' 'ENERGIA_PONTOS_MODERADA=""'; roda "$d" aplicar >/dev/null 2>&1
confere "a chave esvaziada devolve a derivada de fábrica, byte a byte" 'cmp -s "$(derivada "$d" moderada)" "$T/moderada-de-fabrica.json"'
while IFS='|' read -r -u 3 caso pontos motivo; do
  conf "$d" 'ENERGIA_PERFIL_TOMADA="equilibrado"' "ENERGIA_PONTOS_MODERADA=\"$pontos\""
  : > "$d/falso/chamadas.log"; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
  igual "pontos recusados ($caso): vale a curva de fábrica, o aplicar acusa o motivo e nada é chamado" \
    "$rc $(cmp -s "$(derivada "$d" moderada)" "$T/moderada-de-fabrica.json" && echo fabrica) $(grep -c "FALHOU ventoinha: ENERGIA_PONTOS_MODERADA recusada: .*$motivo" "$T/v.txt") $(grep -c . "$T/v.txt") $(mexeu "$d")" \
    "1 fabrica 1 1 0"
  igual "pontos recusados ($caso): o estado mostra os de fábrica, sem acusar e sem soltar o perfil" \
    "$(roda "$d" estado 2>&1 | grep -E 'FALHOU|^perfil_solto|^curva_moderada' | tr '\n' ' ')" "perfil_solto=nao curva_moderada=35,55:50,65:70,75:85,82:100 "
done 3<<'FIM'
temperatura que desce|35,60:50,55:70,82:100|a temperatura tem de subir
temperatura repetida|35,55:50,55:70,82:100|a temperatura tem de subir
temperatura abaixo de 30|35,29:50,82:100|de 30 a 95
temperatura acima de 95|35,55:50,96:100|de 30 a 95
giro que desce|35,55:70,65:50,82:100|o giro não pode descer
giro acima de 100|35,55:50,82:101|até 100
giro abaixo do piso|19,55:50,65:70,82:100|de 20 a 100
sem 100%|35,55:50,65:70,82:90|100% de giro
100% tarde demais|35,55:50,65:70,85:100|até 84
um ponto só|35,82:100|de 2 a 6 pontos
sete pontos|35,40:40,45:50,50:60,55:70,60:80,65:90,70:100|de 2 a 6 pontos
só o piso|35|a forma é
vírgula dobrada|35,55:50,,82:100|a forma é
número comprido demais|35,55:50,0082:100|a forma é
lixo com comando|35,55:50,$(logger):100|só valem dígitos
lixo com ponto e vírgula|35,55:50;82:100|só valem dígitos
lixo com letra|35,55:50,8a:100|só valem dígitos
FIM
conf "$d" 'ENERGIA_PERFIL_TOMADA="equilibrado"' 'ENERGIA_PONTOS_SILENCIOSA="20,60:35,50:55,84:100"'
: > "$d/falso/chamadas.log"; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "pontos recusados de uma curva fora do ar: o aplicar acusa do mesmo jeito, e a curva no ar fica como está" \
  "$rc $(grep -c 'FALHOU ventoinha: ENERGIA_PONTOS_SILENCIOSA recusada: ' "$T/v.txt") $(escolhida "$d") $(mexeu "$d")" "1 1 Note X (Meow moderada) 0"
conf "$d" 'ENERGIA_PERFIL_TOMADA="economia"' 'ENERGIA_PONTOS_SILENCIOSA="25,58:40,68:60,76:80,84:100"'; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "pontos próprios na silenciosa: a volta também é 7 °C abaixo, e não os 8 da tabela de fábrica dela" \
  "$rc $(escolhida "$d") $(limiares "$(derivada "$d" silenciosa)")" "0 Note X (Meow silenciosa) 0/0/25 58/51/40 68/61/60 76/69/80 84/77/100"
igual "o verbo pontos, que o meow consulta antes de gravar, recusa pelo limite desta máquina (crítica 88) e aceita na folga" \
  "$(roda "$d" pontos moderada '35,55:50,85:100' 2>&1 | grep -c 'pontos recusados: .*até 84') $(roda "$d" pontos moderada '35, 55:50,084:100' 2>/dev/null)" "1 35,55:50,84:100"

d="$(maquina vento-pontos-frio)"; com_nbfc "$d" 72; conf "$d" 'ENERGIA_PERFIL_TOMADA="equilibrado"'
roda "$d" aplicar >/dev/null 2>&1; cp "$(derivada "$d" moderada)" "$T/moderada-fria.json"
conf "$d" 'ENERGIA_PERFIL_TOMADA="equilibrado"' 'ENERGIA_PONTOS_MODERADA="35,55:50,69:100"'; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "o limite dos 100% vem da crítica da config da máquina (72): 69 °C é tarde demais aqui" \
  "$rc $(grep -c 'recusada: .*até 68' "$T/v.txt") $(cmp -s "$(derivada "$d" moderada)" "$T/moderada-fria.json" && echo fabrica)" "1 1 fabrica"
conf "$d" 'ENERGIA_PERFIL_TOMADA="equilibrado"' 'ENERGIA_PONTOS_MODERADA="35,55:50,68:100"'; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "e 68 °C, na folga de 4 °C, é aceito" "$rc $(limiares "$(derivada "$d" moderada)")" "0 0/0/35 55/48/50 68/61/100"
d="$(maquina vento-pontos-quebra)"; com_nbfc "$d" 70; sed -i 's/"CriticalTemperature": 70,/"CriticalTemperature":\n  70,/' "$d/$BASE_X"
conf "$d" 'ENERGIA_PERFIL_TOMADA="equilibrado"' 'ENERGIA_PONTOS_MODERADA="35,55:50,67:100"'; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "a crítica escrita em duas linhas na config da máquina (70) vale como o NBFC a lê: 67 °C é tarde demais" \
  "$rc $(grep -c '"CriticalTemperature"' "$d/$BASE_X") $(grep -c '"CriticalTemperature": *[0-9]' "$d/$BASE_X") $(grep -c 'recusada: .*até 66' "$T/v.txt")" "1 1 0 1"
conf "$d" 'ENERGIA_PERFIL_TOMADA="equilibrado"' 'ENERGIA_PONTOS_MODERADA="35,55:50,66:100"'; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "e a 66 °C a derivada traz os pontos dela sem deslizar" "$rc $(limiares "$(derivada "$d" moderada)") $(roda "$d" estado | grep '^curva_moderada')" \
  "0 0/0/35 55/48/50 66/59/100 curva_moderada=35,55:50,66:100"
giro_em() { local IFS=, p g; local -a ps; read -r -a ps <<< "$1"; g="${ps[0]}"; for p in "${ps[@]:1}"; do [ "$2" -lt "${p%:*}" ] || g="${p#*:}"; done; echo "$g"; }
acima() { local t f m; for ((t = 0; t <= 100; t++)); do f="$(giro_em "$1" "$t")"; m="$(giro_em "$2" "$t")"; [ "$f" -gt "$m" ] || [ "$m" = 100 ] || return 1; done; }
d="$(maquina vento-forte)"; com_nbfc "$d"
roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "sem chave nenhuma, o desempenho vai à forte: mais uma derivada da config da máquina, e o serviço recomeça uma vez" \
  "$rc $(escolhida "$d") $(grep -c 'systemctl restart nbfc' "$d/falso/chamadas.log") $(grep -c 'ventoinha: curva forte (desempenho)' "$T/v.txt")" "0 Note X (Meow forte) 1 1"
igual "a forte tem os limiares de fábrica dela, com a volta 7 °C abaixo" "$(limiares "$(derivada "$d" forte)")" "0/0/45 50/43/60 60/53/80 70/63/90 78/71/100"
confere "a forte só troca os limiares: 100% abaixo da temperatura crítica, registradores intactos" 'confere_curva "$d/$BASE_X" "$(derivada "$d" forte)"'
igual "o NBFC gira a forte como ela foi desenhada, subindo e descendo" "$(giro_no_nbfc "$(derivada "$d" forte)" 49 50 60 70 78 70 63 42)" "49:45 50:60 60:80 70:90 78:100 70:90 63:80 42:45"
confere "de fábrica, a forte gira acima da moderada em todo o trecho e chega aos 100% antes dela" \
  'acima "$(roda "$d" pontos forte)" "$(roda "$d" pontos moderada)" && ! acima "$(roda "$d" pontos moderada)" "$(roda "$d" pontos forte)" && [ "$(giro_em "$(roda "$d" pontos forte)" 78)" = 100 ] && [ "$(giro_em "$(roda "$d" pontos moderada)" 78)" != 100 ]'
igual "o estado diz a forte no ar e no desempenho" "$(roda "$d" estado | grep -E '^ventoinha=|^ventoinha_desempenho=|^perfil_solto' | tr '\n' ' ')" "perfil_solto=nao ventoinha=forte ventoinha_desempenho=forte "
: > "$d/falso/chamadas.log"; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "a 2ª passada com a forte no ar não escreve nem imprime" "$rc [$(cat "$T/v.txt")] $(mexeu "$d")" "0 [] 0"
cp "$(derivada "$d" forte)" "$T/forte-de-fabrica.json"
conf "$d" 'ENERGIA_PONTOS_FORTE="50, 48:70,58:90,70:100"'; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "os pontos da forte também são de quem usa: a derivada traz exatamente esses limiares" "$rc $(limiares "$(derivada "$d" forte)") $(roda "$d" estado | grep '^curva_forte')" "0 0/0/50 48/41/70 58/51/90 70/63/100 curva_forte=50,48:70,58:90,70:100"
conf "$d" 'ENERGIA_PONTOS_FORTE="19,48:70,70:100"'; : > "$d/falso/chamadas.log"; roda "$d" aplicar > "$T/v.txt" 2>&1; rc=$?
igual "pontos recusados na forte: volta a de fábrica, byte a byte, e o aplicar acusa o motivo" \
  "$rc $(cmp -s "$(derivada "$d" forte)" "$T/forte-de-fabrica.json" && echo fabrica) $(grep -c 'FALHOU ventoinha: ENERGIA_PONTOS_FORTE recusada: .*de 20 a 100' "$T/v.txt")" "1 fabrica 1"
conf "$d" 'ENERGIA_PERFIL_TOMADA="economia"' 'ENERGIA_CURVA_ECONOMIA="forte"'; roda "$d" aplicar >/dev/null 2>&1
igual "a forte pode ser escolhida em qualquer perfil, como as outras" "$(escolhida "$d") $(roda "$d" estado | grep '^ventoinha_economia=')" "Note X (Meow forte) ventoinha_economia=forte"
conf "$d" 'ENERGIA_CURVA_DESEMPENHO="original"'; roda "$d" aplicar >/dev/null 2>&1
igual "com a original escolhida no desempenho, a config da máquina volta" "$(escolhida "$d")" "Note X"
conf "$d"; roda "$d" aplicar >/dev/null 2>&1; roda "$d" ventoinha-original >/dev/null 2>&1
igual "o desinstalar também tira a derivada da forte" "$(escolhida "$d") $(find "$d/nm/var/lib/nbfc/configs" -name '*Meow*' | grep -c .)" "Note X 0"
confere "as três curvas estão no exemplo, no chave-etapa e na página, com o padrão de fábrica" \
  'for par in DESEMPENHO:forte EQUILIBRADO:moderada ECONOMIA:silenciosa; do k="ENERGIA_CURVA_${par%%:*}"; grep -qE "^$k=\"${par##*:}\" +# original \| forte \| moderada \| silenciosa" "$RAIZ/meow.conf.exemplo" && grep -qP "^$k\tenergia\tsim$" "$RAIZ/dados/contratos/chave-etapa.tsv" && grep -q "c: \"$k\"" "$RAIZ/scripts/app/pagina/lugares.js" || exit 1; done'
mkdir -p "$T/vcasa/.config/meow" "$T/vbin"; printf 'PACK="meowsystem"\nENERGIA_CURVA_ECONOMIA="silenciosa" # nota\n' > "$T/vcasa/.config/meow/meow.conf"
printf '#!/bin/bash\necho "$*" >> "%s/vsudo"\n' "$T" > "$T/vbin/sudo"; chmod +x "$T/vbin/sudo"
mkdir -p "$T/vponte"; printf 'lar=%s\n' "$T/vcasa" > "$T/vponte/perfil"; cp "$T/vbin/sudo" "$T/vponte/ponte_root.sh"
ventoinhas() { env -u MEOW_CONF -u MEOW_DRY_RUN -u MEOW_SO_LE HOME="$T/vcasa" XDG_CONFIG_HOME="$T/vcasa/.config" XDG_STATE_HOME="$T/vcasa/.state" PATH="$T/vbin:$PATH" MEOW_RAIZ="$RAIZ" MEOW_CONF="$T/vcasa/.config/meow/meow.conf" MEOW_PONTE="$T/vponte/ponte_root.sh" MEOW_ENERGIA_VAR="$T/vcasa/sem-mapa" "$RAIZ/scripts/meow" ventoinhas "$@"; }
ventoinhas economia moderada > "$T/v.txt" 2>&1; rc=$?
igual "meow ventoinhas grava a chave, guarda a nota e pede o aplicar à ponte" "$rc $(grep '^ENERGIA_CURVA' "$T/vcasa/.config/meow/meow.conf") $(grep -c 'energia-aplicar' "$T/vsudo")" '0 ENERGIA_CURVA_ECONOMIA="moderada" # nota 1'
ventoinhas economia turbo > "$T/v.txt" 2>&1; rc=$?
igual "curva que não existe é recusada sem gravar" "$rc $(grep -c moderada "$T/vcasa/.config/meow/meow.conf")" "2 1"
mkdir -p "$T/vnm"; : > "$T/vsudo"
pontos() { MEOW_ENERGIA_NM_RAIZ="$T/vnm" ventoinhas pontos "$@"; }
chave_dos_pontos() { grep '^ENERGIA_PONTOS' "$T/vcasa/.config/meow/meow.conf" | tr '\n' ' '; }
igual "meow ventoinhas pontos <curva>, sem a chave, mostra os pontos de fábrica" "$(pontos moderada 2>&1)" "  moderada: 35,55:50,65:70,75:85,82:100"
pontos moderada '30, 050:40,60:60,70:80,84:100' > "$T/v.txt" 2>&1; rc=$?
igual "meow ventoinhas pontos <curva> <pontos> grava a chave normalizada e pede o aplicar à ponte" "$rc $(chave_dos_pontos)$(grep -c 'energia-aplicar' "$T/vsudo")" \
  '0 ENERGIA_PONTOS_MODERADA="30,50:40,60:60,70:80,84:100" 1'
igual "e daí em diante mostra os pontos dela" "$(pontos moderada 2>&1)" "  moderada: 30,50:40,60:60,70:80,84:100"
igual "meow ventoinhas pontos, sem curva, mostra as três" "$(pontos 2>&1 | tr '\n' '|')" "  forte: 45,50:60,60:80,70:90,78:100|  moderada: 30,50:40,60:60,70:80,84:100|  silenciosa: 20,60:35,70:55,78:75,84:100|"
pontos moderada '35,60:50,55:70,82:100' > "$T/v.txt" 2>&1; rc=$?
igual "pontos recusados não são gravados nem aplicados, e o motivo sai na tela" "$rc $(chave_dos_pontos)$(grep -c 'energia-aplicar' "$T/vsudo") $(grep -c 'a temperatura tem de subir' "$T/v.txt")" \
  '2 ENERGIA_PONTOS_MODERADA="30,50:40,60:60,70:80,84:100" 1 1'
pontos moderada '35,55:50,$(logger):100' > "$T/v.txt" 2>&1; rc=$?
igual "lixo também não: a chave fica como estava" "$rc $(chave_dos_pontos)$(grep -c 'energia-aplicar' "$T/vsudo")" '2 ENERGIA_PONTOS_MODERADA="30,50:40,60:60,70:80,84:100" 1'
pontos original '35,55:50,82:100' > "$T/v.txt" 2>&1; rc=$?
igual "a original não tem pontos: é a da própria máquina" "$rc $(chave_dos_pontos)" '2 ENERGIA_PONTOS_MODERADA="30,50:40,60:60,70:80,84:100" '
pontos moderada padrao > "$T/v.txt" 2>&1; rc=$?
igual "meow ventoinhas pontos <curva> padrao esvazia a chave e pede o aplicar" "$rc $(chave_dos_pontos)$(grep -c 'energia-aplicar' "$T/vsudo")" '0 ENERGIA_PONTOS_MODERADA="" 2'
igual "e a curva volta aos pontos de fábrica" "$(pontos moderada 2>&1)" "  moderada: 35,55:50,65:70,75:85,82:100"
sed -i 's/^ENERGIA_PONTOS_MODERADA=.*/ENERGIA_PONTOS_MODERADA="35,60:50,55:70,82:100"/' "$T/vcasa/.config/meow/meow.conf"
pontos moderada > "$T/v.txt" 2>&1; rc=$?
igual "chave recusada escrita à mão: o meow mostra os de fábrica, diz o motivo e sai 1" \
  "$rc $(grep -c '^  moderada: 35,55:50,65:70,75:85,82:100$' "$T/v.txt") $(grep -c 'ENERGIA_PONTOS_MODERADA recusada: a temperatura tem de subir' "$T/v.txt") $(grep -c 'energia-aplicar' "$T/vsudo")" "1 1 1 2"
confere "a ajuda do meow ventoinhas ensina os pontos" 'ventoinhas --help 2>&1 | grep -q "meow ventoinhas pontos <curva> \[<pontos>|padrao\]"'
pontos forte '50,48:70,58:90,70:100' > "$T/v.txt" 2>&1; rc=$?
igual "meow ventoinhas pontos forte <pontos> grava a chave da forte e pede o aplicar" "$rc $(grep -c '^ENERGIA_PONTOS_FORTE="50,48:70,58:90,70:100"$' "$T/vcasa/.config/meow/meow.conf") $(grep -c 'energia-aplicar' "$T/vsudo")" "0 1 3"
ventoinhas desempenho forte > "$T/v.txt" 2>&1; rc=$?
igual "meow ventoinhas desempenho forte grava a curva nova do perfil" "$rc $(grep -c '^ENERGIA_CURVA_DESEMPENHO="forte"' "$T/vcasa/.config/meow/meow.conf") $(grep -c 'energia-aplicar' "$T/vsudo")" "0 1 4"
confere "a ajuda e a completion dizem a forte" 'ventoinhas --help 2>&1 | grep -q "curva: original, forte, moderada, silenciosa" && grep -q "_values .curva. original forte moderada silenciosa" "$RAIZ/dados/zsh/_meow" && grep -q "_values .curva. forte moderada silenciosa" "$RAIZ/dados/zsh/_meow"'
confere "as três chaves dos pontos estão no exemplo (vazias), no chave-etapa, na página, na ajuda da etapa e na completion" \
  'for k in FORTE MODERADA SILENCIOSA; do k="ENERGIA_PONTOS_$k"; grep -qE "^$k=\"\" +# " "$RAIZ/meow.conf.exemplo" && grep -qP "^$k\tenergia\tsim$" "$RAIZ/dados/contratos/chave-etapa.tsv" && grep -q "c: \"$k\", r: \"$(grep -B3 "^$k=" "$RAIZ/meow.conf.exemplo" | sed -n "s/^# @ //p")\"" "$RAIZ/scripts/app/pagina/lugares.js" && bash "$ETAPA" --help | grep -q "$k" || exit 1; done; grep -q "pontos:" "$RAIZ/dados/zsh/_meow"'
confere "o desligar da ponte devolve a ventoinha antes de apagar o energia.sh" \
  'sed -n "/^etapa_ponte_root()/,/^}/p" "$RAIZ/install.sh" | grep -A20 "ventoinha-original" | grep -q "rm -rf /usr/local/lib/meowsystem"'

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
confere "nenhum dos dois cita hostname nem modelo de máquina" '! grep -niE "nitro|portatil|portátil|andromeda|spellbook|meow-portatil|ANV15|AN515|predator([^_]|$)" "$ENERGIA" "$ETAPA"'

[ "$falhas" = 0 ] && echo "energia: tudo verde" || echo "energia: $falhas caso(s) falharam"
[ "$falhas" = 0 ]
