#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
ENERGIA="${ENERGIA:-$RAIZ/scripts/energia.sh}"
T="$(mktemp -d)"; trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$T"' EXIT
falhas=0
ok()    { printf '  ok    %s\n' "$1"; }
falha() { printf '  FALHA %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/        /'; falhas=$((falhas + 1)); }
confere() { if (set +o pipefail; eval "$2"); then ok "$1"; else falha "$1" "${3:-}"; fi; }
igual() { if [ "$2" = "$3" ]; then ok "$1"; else falha "$1" "veio:     $(printf '%s' "$2" | tr '\n' ' ')
esperado: $(printf '%s' "$3" | tr '\n' ' ')"; fi; }

MAX=4850000
BASE=3801000
R5800X="AMD Ryzen 7 5800X 8-Core Processor"
FALSOS="$T/falsos"; mkdir -p "$FALSOS"
printf '#!/bin/bash\necho "${FALSO_UID:-0}"\n' > "$FALSOS/id"
printf '#!/bin/bash\necho "logger $*" >> "$FALSO/chamadas.log"\n' > "$FALSOS/logger"
cat > "$FALSOS/busctl" <<'FIM'
#!/bin/bash
echo "busctl $*" >> "$FALSO/chamadas.log"
case "${@: -1}" in Performance|Balanced|Battery) echo "${@: -1}" > "$FALSO/s76" ;; esac
FIM
cat > "$FALSOS/system76-power" <<'FIM'
#!/bin/bash
echo "system76-power $*" >> "$FALSO/chamadas.log"
[ "$1" = profile ] && [ -e "$FALSO/s76" ] || exit 1
printf 'Power Profile: %s\nCPU: ok\n' "$(cat "$FALSO/s76")"
FIM
chmod 755 "$FALSOS"/*

maquina() {
  local d="$T/$1" i p u
  mkdir -p "$d/bin" "$d/falso" "$d/var" "$d/nm" "$d/sys/class/hwmon/hwmon2" "$d/sys/class/power_supply/ACAD" "$d/sys/devices/system/cpu/cpufreq"
  for u in cat grep sed awk head dirname find sort rm mkdir mv flock; do ln -s "$(command -v "$u")" "$d/bin/$u"; done
  cp "$FALSOS"/* "$d/bin/"
  for i in 0 1; do
    p="$d/sys/devices/system/cpu/cpu$i"; mkdir -p "$p/cpufreq" "$p/acpi_cppc"
    echo amd-pstate-epp > "$p/cpufreq/scaling_driver"; echo performance > "$p/cpufreq/scaling_governor"
    echo "performance powersave" > "$p/cpufreq/scaling_available_governors"
    echo performance > "$p/cpufreq/energy_performance_preference"
    echo "default performance balance_performance balance_power power" > "$p/cpufreq/energy_performance_available_preferences"
    echo "$MAX" > "$p/cpufreq/scaling_max_freq"; echo "$MAX" > "$p/cpufreq/cpuinfo_max_freq"
    echo 3801 > "$p/acpi_cppc/nominal_freq"
  done
  echo 1 > "$d/sys/devices/system/cpu/cpufreq/boost"
  echo k10temp > "$d/sys/class/hwmon/hwmon2/name"; echo 60000 > "$d/sys/class/hwmon/hwmon2/temp1_input"
  echo Mains > "$d/sys/class/power_supply/ACAD/type"; echo 1 > "$d/sys/class/power_supply/ACAD/online"
  printf 'processor\t: 0\nvendor_id\t: AuthenticAMD\nmodel name\t: %s\nprocessor\t: 1\nmodel name\t: %s\n' "$2" "$2" > "$d/cpuinfo"
  printf 'cpu  0 0 0 0 0 0 0 0\ncpu0 0 0 0 0 0 0 0 0\ncpu1 0 0 0 0 0 0 0 0\nintr 0\n' > "$d/stat"
  echo Performance > "$d/falso/s76"; : > "$d/falso/chamadas.log"; echo boot-1 > "$d/boot"
  echo "$d"
}
roda() {
  local d="$1"; shift
  timeout 60 env -i PATH="$d/bin" FALSO="$d/falso" FALSO_UID="${FALSO_UID:-0}" MEOW_ENERGIA_SYS="$d/sys" \
    MEOW_ENERGIA_NM_RAIZ="$d/nm" MEOW_ENERGIA_CONF="$d/meow.conf" MEOW_ENERGIA_REARME="$d/falso/rearme" \
    MEOW_ENERGIA_LOCK="$d/falso/lock" MEOW_ENERGIA_VAR="$d/var" MEOW_ENERGIA_BOOT="$d/boot" \
    MEOW_ENERGIA_CPUINFO="$d/cpuinfo" MEOW_ENERGIA_STAT="$d/stat" MEOW_ENERGIA_TURBO_LACO="$d/falso/laco" \
    MEOW_ENERGIA_TURBO_PAUSA="${PAUSA:-0}" MEOW_ENERGIA_TURBO_VOLTAS="${VOLTAS:-}" MEOW_ENERGIA_TURBO_DIARIO="$d/falso/diario" \
    "$BASH" "$ENERGIA" "$@"
}
teto() { cat "$1/sys/devices/system/cpu/cpu$2/cpufreq/scaling_max_freq"; }
diario() { { tr '\n' ' ' < "$1/falso/diario"; } 2>/dev/null | sed 's/ $//'; }
roteiro() {
  local d="$1" arq="$T/${1##*/}.roteiro" temp="$1/sys/class/hwmon/hwmon2/temp1_input"
  cat > "$arq"
  rm -f "$d/stat" "$d/var/energia-turbo"; mkfifo "$d/stat" "$d/var/energia-turbo"
  [ ! -e "$temp" ] || { rm -f "$temp"; mkfifo "$temp"; }
  (
    u=0; i=0; modo=medida
    while read -r l t m; do
      [ -z "$m" ] || modo="$m"
      u=$((u + l)); i=$((i + 100 - l))
      printf 'cpu  %s 0 0 %s 0 0 0 0\ncpu0 %s 0 0 %s 0 0 0 0\ncpu1 0 0 0 %s 0 0 0 0\nintr 0\n' "$u" "$((i + u + i))" "$u" "$i" "$((u + i))" > "$d/stat"
      [ ! -p "$temp" ] || echo "$((t * 1000))" > "$temp"
      echo "$modo" > "$d/var/energia-turbo"
    done < "$arq"
  ) &
  VOLTAS="$(grep -c . "$arq")"
}
espera() { local n=0; until eval "$1"; do n=$((n + 1)); [ "$n" -lt 100 ] || return 1; sleep 0.05; done; }

printf '\n1. a tabela: um processador só, e fora dela nada muda\n'
for cpu in "AMD Ryzen 7 5800X3D 8-Core Processor" "13th Gen Intel(R) Core(TM) i9-13900H" "AMD Ryzen 5 7535HS with Radeon Graphics"; do
  d="$(maquina "fora-$(echo "$cpu" | tr -dc 'a-zA-Z0-9')" "$cpu")"
  echo 3000000 > "$d/sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq"
  roda "$d" turbo-aqui; rc_aqui=$?
  VOLTAS=3 roda "$d" turbo > "$T/fora.txt" 2>&1; rc=$?
  roda "$d" turbo-devolver; roda "$d" aplicar > /dev/null 2>&1
  estado="$(roda "$d" estado)"
  igual "$cpu: turbo-aqui diz não, o laço sai na hora sem escrever, o devolver não escreve, o aplicar não grava modo e o estado não tem linha do turbo" \
    "$rc_aqui $rc $(cat "$T/fora.txt") $(diario "$d") $([ -e "$d/falso/laco" ] && echo laco) $([ -e "$d/var/energia-turbo" ] && echo modo) $(grep -c '^turbo' <<< "$estado")" "1 0     0"
done
d="$(maquina fora-cmd "AMD Ryzen 7 5800X3D 8-Core Processor")"
echo 3000000 > "$d/sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq"
roda "$d" aplicar > /dev/null 2>&1
igual "o 5800X3D não casa: o aplicar destrava como sempre fez" "$(teto "$d" 0)" "$MAX"
d="$(maquina dentro "$R5800X")"
roda "$d" turbo-aqui; rc=$?
igual "o 5800X casa (o nome que o kernel dá, com o espaço antes do resto)" "$rc" 0
igual "o estado do 5800X tem o turbo no ar (sempre, com o laço parado) e o de cada perfil, nos padrões" \
  "$(roda "$d" estado | grep '^turbo' | tr '\n' ' ')" "turbo=sempre turbo_desempenho=medida turbo_equilibrado=medida turbo_economia=frio "
printf 'ENERGIA_TURBO_DESEMPENHO="frio"\nENERGIA_TURBO_ECONOMIA="voa"\n' > "$d/meow.conf"
igual "a chave escrita vale; a que não é modo cai no padrão" \
  "$(roda "$d" estado | grep '^turbo_' | tr '\n' ' ')" "turbo_desempenho=frio turbo_equilibrado=medida turbo_economia=frio "
FALSO_UID=1000 VOLTAS=1 roda "$d" turbo > "$T/sem-root.txt" 2>&1; rc=$?
igual "sem root, o laço recusa e não escreve" "$rc $(grep -c 'precisa de root' "$T/sem-root.txt") $(diario "$d")" "1 1 "

printf '\n2. à medida: sobe com a demanda, desce com o calor, entre o piso e o teto\n'
d="$(maquina medida "$R5800X")"
roteiro "$d" <<'FIM'
0 60 medida
100 70
100 70
100 70
100 70
100 70
100 70
100 70
100 82
100 86
100 86
100 90
100 90
100 90
100 90
100 90
100 90
30 70
FIM
roda "$d" turbo > "$T/medida.txt" 2>&1; rc=$?
igual "parado fica na base; com um núcleo cheio e frio sobe 200 MHz por volta até o máximo; 80 a 85 °C segura; 85 desce 100; 89 desce 300 até o piso de 3,2 GHz; ocioso volta à base; ao sair devolve o máximo" \
  "$rc $(diario "$d")" \
  "0 3801000 4001000 4201000 4401000 4601000 4801000 4850000 4750000 4650000 4350000 4050000 3750000 3450000 3200000 3801000 4850000"
igual "ao sair, todos os núcleos ficam no máximo e o PID do laço some" "$(teto "$d" 0) $(teto "$d" 1) $([ -e "$d/falso/laco" ] && echo laco)" "$MAX $MAX "
igual "o diário do laço diz só a troca de modo" "$(cat "$T/medida.txt")" "turbo: medida"
d="$(maquina medida-meio "$R5800X")"
roteiro "$d" <<'FIM'
0 60 medida
60 70
61 70
45 70
61 70
30 70
FIM
roda "$d" turbo > /dev/null 2>&1
igual "61% num núcleo pede; entre 31 e 60% segura o que tem, para o jogo que oscila não perder a velocidade; 30% volta à base" "$(diario "$d")" "3801000 4001000 4201000 3801000 4850000"
d="$(maquina sem-sensor "$R5800X")"
rm -f "$d/sys/class/hwmon/hwmon2/temp1_input"
roteiro "$d" <<'FIM'
0 60 medida
100 60
100 60
FIM
roda "$d" turbo > /dev/null 2>&1
igual "sem leitura de temperatura, conta como quente e desce" "$(diario "$d")" "3801000 3501000 3201000 4850000"

printf '\n3. frio: nunca passa da base, desce cedo, sobe só abaixo de 72 °C\n'
d="$(maquina frio "$R5800X")"
roteiro "$d" <<'FIM'
0 60 frio
100 60
100 77
100 74
100 83
100 83
100 83
100 83
100 83
0 70
0 70
FIM
roda "$d" turbo > /dev/null 2>&1
igual "base; frio não sobe da base; 76 desce 100; 72 a 76 segura; 82 desce 300 até o piso de 2,6 GHz; abaixo de 72 sobe 200; ao sair, o máximo" \
  "$(diario "$d")" "3801000 3701000 3401000 3101000 2801000 2600000 2800000 3000000 4850000"

printf '\n4. o modo troca com o laço de pé, e quem mexe no teto\n'
d="$(maquina troca "$R5800X")"
roteiro "$d" <<'FIM'
100 70 sempre
100 70
100 70 medida
100 70
100 70 sempre
FIM
roda "$d" turbo > "$T/troca.txt" 2>&1
igual "sempre é o máximo; trocar para à medida recomeça da base; voltar a sempre devolve o máximo; escreve só quando o teto muda" \
  "$(diario "$d")" "4850000 3801000 4001000 4850000 4850000"
igual "cada troca de modo vai ao diário uma vez" "$(tr '\n' '|' < "$T/troca.txt")" "turbo: sempre|turbo: medida|turbo: sempre|"
d="$(maquina de-fora "$R5800X")"
VOLTAS=1 roda "$d" turbo > /dev/null 2>&1
igual "o teto da partida (o máximo) desce à base na primeira volta" "$(diario "$d")" "3801000 4850000"

printf '\n5. o laço não cria processo por volta e para na hora\n'
d="$(maquina sem-fork "$R5800X")"
for u in cat grep sed awk head rm mkdir mv; do
  rm "$d/bin/$u"; printf '#!/bin/bash\necho %s >> "$FALSO/execs"\nexec %s "$@"\n' "$u" "$(command -v "$u")" > "$d/bin/$u"; chmod 755 "$d/bin/$u"
done
VOLTAS=2 roda "$d" turbo > /dev/null 2>&1; poucas="$(grep -c . "$d/falso/execs")"; : > "$d/falso/execs"
VOLTAS=40 roda "$d" turbo > /dev/null 2>&1; muitas="$(grep -c . "$d/falso/execs")"
igual "40 voltas chamam os mesmos programas que 2 (só na partida e na saída)" "$muitas" "$poucas"
corpo="$(sed -n '/^turbo() {/,/^}/p' "$ENERGIA" | sed -n '/^  while :; do/,/^  done/p')"
confere "dentro do laço não há \$( nem crase (subshell por volta)" '[ -n "$corpo" ] && ! grep -qE "\\\$\([^(]|\`" <<< "$corpo"' "$corpo"
d="$(maquina parar "$R5800X")"
PAUSA=30 roda "$d" turbo > /dev/null 2>&1 &
espera '[ -s "$d/falso/laco" ] && [ -s "$d/falso/diario" ]'
pid="$(cat "$d/falso/laco")"; antes="$(date +%s%N)"
kill -TERM "$pid"; espera '! kill -0 "$pid" 2>/dev/null'; ms=$(( ($(date +%s%N) - antes) / 1000000 ))
igual "o TERM (a unidade parando) sai na hora, mesmo no meio da pausa de 30 s, e devolve o máximo" \
  "$(diario "$d") $(teto "$d" 1) $([ -e "$d/falso/laco" ] && echo laco) $([ "$ms" -lt 3000 ] && echo rapido)" "3801000 4850000 $MAX  rapido"
echo 3801000 > "$d/sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq"; echo 3801000 > "$d/sys/devices/system/cpu/cpu1/cpufreq/scaling_max_freq"
roda "$d" turbo-devolver
igual "o turbo-devolver (o ExecStopPost) devolve o máximo mesmo se o laço morreu sem trap" "$(teto "$d" 0) $(teto "$d" 1)" "$MAX $MAX"

printf '\n6. o aplicar e o laço: o aplicar não destrava por cima do laço\n'
d="$(maquina aplicar "$R5800X")"
PAUSA=30 roda "$d" turbo > /dev/null 2>&1 &
espera '[ -s "$d/falso/laco" ] && [ "$(teto "$d" 1)" = "$BASE" ]'
roda "$d" aplicar > "$T/ap1.txt" 2>&1; rc=$?
estado="$(roda "$d" estado)"
igual "o aplicar não destrava por cima do laço: o teto fica na base, o modo do perfil vai ao arquivo e o doctor não acusa perfil solto" \
  "$rc $(teto "$d" 0) $(cat "$d/var/energia-turbo") $(grep -c 'destravada' "$T/ap1.txt") $(grep '^perfil_solto=\|^turbo=' <<< "$estado" | tr '\n' ' ')" \
  "0 $BASE medida 0 perfil_solto=nao turbo=medida "
roda "$d" aplicar > "$T/ap2.txt" 2>&1
igual "a segunda passada não regrava o modo" "$(grep -c 'turbo:' "$T/ap2.txt")" "0"
echo 'ENERGIA_TURBO_DESEMPENHO="sempre"' > "$d/meow.conf"
roda "$d" aplicar > "$T/ap3.txt" 2>&1
igual "com sempre, o aplicar destrava como antes e grava o modo" "$(teto "$d" 0) $(cat "$d/var/energia-turbo") $(grep -c 'destravada' "$T/ap3.txt")" "$MAX sempre 1"
kill -TERM "$(cat "$d/falso/laco")"; espera '[ ! -e "$d/falso/laco" ]'
echo 'ENERGIA_TURBO_DESEMPENHO="medida"' > "$d/meow.conf"
echo 3801000 > "$d/sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq"; echo 3801000 > "$d/sys/devices/system/cpu/cpu1/cpufreq/scaling_max_freq"
estado="$(roda "$d" estado)"
igual "com o laço parado, o teto baixo é solto como antes, e o turbo no ar é sempre" "$(grep '^perfil_solto=\|^turbo=' <<< "$estado" | tr '\n' ' ')" "perfil_solto=sim turbo=sempre "
roda "$d" aplicar > "$T/ap4.txt" 2>&1
igual "com o laço parado, o aplicar destrava como sempre fez" "$(teto "$d" 0) $(grep -c 'destravada' "$T/ap4.txt")" "$MAX 1"
echo $$ > "$d/falso/laco"
echo 3801000 > "$d/sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq"
roda "$d" aplicar > /dev/null 2>&1
igual "um PID que não é o laço não segura o teto" "$(teto "$d" 0)" "$MAX"

printf '\n7. a unidade, o meow e os lugares\n'
U="$RAIZ/dados/ponte/meowsystem-energia-turbo.service"
confere "a unidade roda o turbo do energia.sh instalado, devolve o máximo ao parar, sobe de novo só se cair e entra no boot" \
  'grep -qx "Type=simple" "$U" && [ "$(grep -c "^ExecStart=" "$U")" = 1 ] && grep -qx "ExecStart=/usr/local/lib/meowsystem/energia.sh turbo" "$U" \
   && grep -qx "ExecStopPost=/usr/local/lib/meowsystem/energia.sh turbo-devolver" "$U" && grep -qx "Restart=on-failure" "$U" \
   && grep -qx "WantedBy=multi-user.target" "$U" && grep -qx "NoNewPrivileges=yes" "$U" && ! grep -qE "^(Environment|EnvironmentFile)=|%" "$U"'
confere "o install só liga o turbo onde a CPU está na tabela, e o PONTE_ROOT=nao e o desinstalador o tiram" \
  'E="$(sed -n "/^etapa_ponte_root() {/,/^}/p" "$RAIZ/install.sh")"; grep -q "turbo-aqui" <<< "$E" && grep -q "enable --now meowsystem-energia-turbo.service" <<< "$E" \
   && grep -q "meowsystem-energia-vigia.service meowsystem-energia-turbo.service" <<< "$E" && grep -q "meowsystem-energia-turbo.service" "$RAIZ/scripts/lib/desinstalar.sh"'
for k in DESEMPENHO EQUILIBRADO ECONOMIA; do
  confere "ENERGIA_TURBO_$k está no exemplo, no contrato das etapas e nos lugares do painel" \
    'grep -q "^ENERGIA_TURBO_$k=" "$RAIZ/meow.conf.exemplo" && grep -qP "^ENERGIA_TURBO_$k\tenergia\t" "$RAIZ/dados/contratos/chave-etapa.tsv" && grep -q "c: \"ENERGIA_TURBO_$k\"" "$RAIZ/scripts/app/pagina/lugares.js"'
done
confere "o zsh completa o meow turbo: perfil e modo" \
  'grep -q "^    .turbo:" "$RAIZ/dados/zsh/_meow" && grep -q "_values .modo. sempre medida frio" "$RAIZ/dados/zsh/_meow"'

mkdir -p "$T/vcasa/.config/meow" "$T/vbin"; printf 'PACK="meowsystem"\nENERGIA_TURBO_EQUILIBRADO="medida" # nota\n' > "$T/vcasa/.config/meow/meow.conf"
printf '#!/bin/bash\necho "$*" >> "%s/vsudo"\n' "$T" > "$T/vbin/sudo"; chmod +x "$T/vbin/sudo"
mkdir -p "$T/vponte"; printf 'lar=%s\n' "$T/vcasa" > "$T/vponte/perfil"; cp "$T/vbin/sudo" "$T/vponte/ponte_root.sh"
turbo_cmd() { env -u MEOW_CONF -u MEOW_DRY_RUN -u MEOW_SO_LE HOME="$T/vcasa" XDG_CONFIG_HOME="$T/vcasa/.config" XDG_STATE_HOME="$T/vcasa/.state" PATH="$T/vbin:$PATH" MEOW_RAIZ="$RAIZ" MEOW_CONF="$T/vcasa/.config/meow/meow.conf" MEOW_PONTE="$T/vponte/ponte_root.sh" "$RAIZ/scripts/meow" turbo "$@"; }
turbo_cmd equilibrado frio > "$T/m.txt" 2>&1; rc=$?
igual "meow turbo grava a chave, guarda a nota e pede o aplicar à ponte" "$rc $(grep '^ENERGIA_TURBO' "$T/vcasa/.config/meow/meow.conf") $(grep -c 'energia-aplicar' "$T/vsudo")" '0 ENERGIA_TURBO_EQUILIBRADO="frio" # nota 1'
turbo_cmd equilibrado voa > "$T/m.txt" 2>&1; rc=$?
igual "modo que não existe é recusado sem gravar" "$rc $(grep -c frio "$T/vcasa/.config/meow/meow.conf") $(grep -c 'modo desconhecido' "$T/m.txt")" "2 1 1"
turbo_cmd --help > "$T/m.txt" 2>&1
confere "a ajuda diz os modos" 'grep -q "sempre, medida, frio" "$T/m.txt"' "$(cat "$T/m.txt")"

printf '\n'
if [ "$falhas" -gt 0 ]; then printf 'energia-turbo: %s falha(s)\n' "$falhas"; exit 1; fi
printf 'energia-turbo: tudo verde\n'
