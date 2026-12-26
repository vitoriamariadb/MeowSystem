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

IT87=devices/platform/it87.2624
K10="devices/pci0000:00/0000:00:18.3"
h3() { echo "$1/sys/class/hwmon/hwmon3"; }
h2() { echo "$1/sys/class/hwmon/hwmon2"; }
maquina() {
  local d="$T/$1" u c
  mkdir -p "$d/bin" "$d/falso" "$d/var" "$d/nm" "$d/sys/class/hwmon" "$d/sys/class/power_supply/ACAD" \
           "$d/sys/$IT87/hwmon/hwmon3" "$d/sys/$K10/hwmon/hwmon2"
  for u in cat grep sed awk head dirname find sort rm mkdir mv flock; do ln -s "$(command -v "$u")" "$d/bin/$u"; done
  cp "$FALSOS"/* "$d/bin/"
  ln -s "../../$IT87/hwmon/hwmon3" "$d/sys/class/hwmon/hwmon3"
  ln -s "../../$K10/hwmon/hwmon2" "$d/sys/class/hwmon/hwmon2"
  echo it8620 > "$(h3 "$d")/name"; echo 45000 > "$(h3 "$d")/temp3_input"
  echo 2300 > "$(h3 "$d")/fan1_input"; echo 0 > "$(h3 "$d")/fan2_input"
  for c in 1 2; do echo 255 > "$(h3 "$d")/pwm$c"; echo 1 > "$(h3 "$d")/pwm${c}_enable"; done
  echo 77 > "$(h3 "$d")/pwm3"; echo 2 > "$(h3 "$d")/pwm3_enable"; echo 33 > "$(h3 "$d")/pwm4"; echo 0 > "$(h3 "$d")/pwm4_enable"
  echo k10temp > "$(h2 "$d")/name"; echo 45000 > "$(h2 "$d")/temp1_input"
  echo Mains > "$d/sys/class/power_supply/ACAD/type"; echo 1 > "$d/sys/class/power_supply/ACAD/online"
  echo Balanced > "$d/falso/s76"; : > "$d/falso/chamadas.log"; echo boot-1 > "$d/boot"
  echo 'ENERGIA_PERFIL_TOMADA="equilibrado"' > "$d/meow.conf"
  echo "$d"
}
mapa() {
  cat > "$1/var/ventoinha-mapa" <<FIM
versao=1
feito=2026-12-26T10:00
classe=desktop
chip=it8620
caminho=$IT87
limite=90
fonte=it8620 $IT87 temp3_input
fonte=k10temp $K10 temp1_input
canal=pwm1 fan1_input ${2:-normal} ventoinha 255 1
canal=pwm2 - invertido ventoinha 255 1
canal=pwm3 - normal bomba 255 1
canal=pwm4 - normal nao-provado 255 0
FIM
}
roda() {
  local d="$1"; shift
  timeout 60 env -i PATH="$d/bin" FALSO="$d/falso" FALSO_UID="${FALSO_UID:-0}" MEOW_ENERGIA_SYS="$d/sys" \
    MEOW_ENERGIA_NM_RAIZ="$d/nm" MEOW_ENERGIA_CONF="$d/meow.conf" MEOW_ENERGIA_REARME="$d/falso/rearme" \
    MEOW_ENERGIA_LOCK="$d/falso/lock" MEOW_ENERGIA_VAR="$d/var" MEOW_ENERGIA_BOOT="$d/boot" \
    MEOW_ENERGIA_CPUINFO="$d/cpuinfo" MEOW_ENERGIA_STAT="$d/stat" MEOW_ENERGIA_TURBO_LACO="$d/falso/laco" \
    MEOW_ENERGIA_VENTO_LACO="$d/falso/laco-vento" MEOW_ENERGIA_VENTO_PAUSA="${PAUSA:-0}" MEOW_ENERGIA_VENTO_VOLTAS="${VOLTAS:-}" \
    "$BASH" "$ENERGIA" "$@"
}
pwm() { cat "$(h3 "$1")/$2" 2>/dev/null; }
canais() { echo "$(pwm "$1" pwm1)/$(pwm "$1" pwm1_enable) $(pwm "$1" pwm2)/$(pwm "$1" pwm2_enable)"; }
sentinelas() { echo "$(pwm "$1" pwm3)/$(pwm "$1" pwm3_enable) $(pwm "$1" pwm4)/$(pwm "$1" pwm4_enable)"; }
curva() { tr '\n' ' ' < "$1/var/ventoinha-curva" 2>/dev/null | sed 's/ $//'; }
recusa() { sed -n 2p "$1/var/ventoinha-recusa" 2>/dev/null; }
historia() { tr '\n' ' ' < "$1/falso/historia" | sed 's/ $//'; }
resumo() { cut -d, -f"$2" "$1/falso/historia" | uniq | tr '\n' ' ' | sed 's/ $//'; }
vezes() { local i; for ((i = 0; i < $1; i++)); do printf '%s\n' "$2"; done; }
tantos() { local i s=""; for ((i = 0; i < $1; i++)); do s="$s $2"; done; echo "${s# }"; }
espera() { local n=0; until eval "$1"; do n=$((n + 1)); [ "$n" -lt 100 ] || return 1; sleep 0.05; done; }

roteiro() {
  local d="$1" arq="$T/${1##*/}.roteiro" a b
  a="$(h3 "$d")/temp3_input"; b="$(h2 "$d")/temp1_input"
  cat > "$arq"
  tail -1 "$arq" | awk '{ print $1, $2, $3 }' >> "$arq"
  rm -f "$a" "$b"; mkfifo "$a" "$b"; : > "$d/falso/historia"; : > "$d/falso/modos"
  (
    n=0; semb=""
    grau() { case "$1" in vazio) echo ;; lixo) echo quente ;; *) echo "$(($1 * 1000))" ;; esac; }
    while read -r t1 t2 rpm gesto; do
      [ "$gesto" != fonte-some ] || { rm -f "$d/sys/class/hwmon/hwmon2"; semb=1; }
      grau "$t1" > "$a"
      [ "$n" = 0 ] || { echo "$(pwm "$d" pwm1),$(pwm "$d" pwm2)" >> "$d/falso/historia"; pwm "$d" pwm1_enable >> "$d/falso/modos"; }
      case "$gesto" in
        vizinho) echo 255 > "$(h3 "$d")/pwm1"; echo 2 > "$(h3 "$d")/pwm1_enable" ;;
        chip) echo it8792 > "$(h3 "$d")/name" ;;
        renumera) mv "$d/sys/$IT87/hwmon/hwmon3" "$d/sys/$IT87/hwmon/hwmon7"; rm -f "$d/sys/class/hwmon/hwmon3"; ln -s "../../$IT87/hwmon/hwmon7" "$d/sys/class/hwmon/hwmon7" ;;
        mapa-some) rm -f "$d/var/ventoinha-mapa" ;;
        mapa-novo) sed 's/^canal=pwm1 .*/canal=pwm1 fan1_input normal bomba 255 1/; s/^feito=.*/feito=2026-12-27T09:00/' "$d/var/ventoinha-mapa" > "$d/var/mapa.x"; mv -f "$d/var/mapa.x" "$d/var/ventoinha-mapa" ;;
        original) echo "curva=original" > "$d/var/ventoinha-curva.x"; mv -f "$d/var/ventoinha-curva.x" "$d/var/ventoinha-curva" ;;
        de-novo) cp "$d/falso/curva.guardada" "$d/var/ventoinha-curva.x"; mv -f "$d/var/ventoinha-curva.x" "$d/var/ventoinha-curva" ;;
      esac
      case "$rpm" in
        -) ;;
        invertida) echo "$((600 + (255 - $(pwm "$d" pwm1)) * 8))" > "$(h3 "$d")/fan1_input" ;;
        direita) echo "$((600 + $(pwm "$d" pwm1) * 8))" > "$(h3 "$d")/fan1_input" ;;
        *) echo "$rpm" > "$(h3 "$d")/fan1_input" ;;
      esac
      [ -n "$semb" ] || grau "$t2" > "$b"
      n=$((n + 1))
    done < "$arq"
  ) > /dev/null 2>&1 &
  ROTEIRO=$!
  VOLTAS="$(grep -c . "$arq")"
}
laco() {
  roda "$1" ventoinha > "$T/laco.txt" 2>&1; RC=$?
  kill "$ROTEIRO" 2>/dev/null; wait "$ROTEIRO" 2>/dev/null
  rm -f "$(h3 "$1")/temp3_input" "$(h2 "$1")/temp1_input"
  { echo 45000 > "$(h3 "$1")/temp3_input"; echo 45000 > "$(h2 "$1")/temp1_input"; } 2>/dev/null
}

printf '\n1. existir o pwm não basta: sem mapa provado, nada de ventoinha\n'
d="$(maquina sem-mapa)"; echo 140 > "$(h3 "$d")/pwm1"
roda "$d" ventoinha-aqui; rc_aqui=$?
roda "$d" aplicar > "$T/s1.txt" 2>&1; rc=$?
VOLTAS=3 roda "$d" ventoinha > "$T/s2.txt" 2>&1; rc_laco=$?
roda "$d" ventoinha-devolver > "$T/s3.txt" 2>&1
igual "há pwm1 e não há mapa: ventoinha-aqui diz não, o estado não fala de ventoinha, e nem o aplicar, nem o laço, nem o devolver mexem em pwm" \
  "$rc_aqui $rc $rc_laco $(roda "$d" estado | grep -c 'ventoinha\|^curva_') [$(cat "$T/s1.txt" "$T/s2.txt" "$T/s3.txt")] $(canais "$d") $([ -e "$d/var/ventoinha-curva" ] && echo curva) $([ -e "$d/falso/laco-vento" ] && echo laco)" \
  "1 0 0 0 [] 140/1 255/1  "

printf '\n2. o mapa vale: o tipo é pwm, e os pontos são os do tipo\n'
d="$(maquina tipo)"; mapa "$d"
roda "$d" ventoinha-aqui; rc=$?
igual "com o mapa provado desta máquina, ventoinha-aqui diz sim" "$rc" 0
igual "o estado tem as linhas do applet, as três curvas do pwm e o tipo do controle; o Desempenho sem chave ganha a forte" \
  "$(roda "$d" estado | grep 'ventoinha\|^curva_' | tr '\n' ' ')" \
  "ventoinha=original ventoinha_desempenho=forte ventoinha_equilibrado=moderada ventoinha_economia=silenciosa curva_forte=50,58:65,64:85,70:100 curva_moderada=45,62:60,68:80,75:100 curva_silenciosa=40,62:50,68:65,75:85,80:100 controle_ventoinha=pwm "
giro_em() { local IFS=, p g; local -a ps; read -r -a ps <<< "$1"; g="${ps[0]}"; for p in "${ps[@]:1}"; do [ "$2" -lt "${p%:*}" ] || g="${p#*:}"; done; echo "$g"; }
acima() { local t f m; for ((t = 0; t <= 100; t++)); do f="$(giro_em "$1" "$t")"; m="$(giro_em "$2" "$t")"; [ "$f" -gt "$m" ] || [ "$m" = 100 ] || return 1; done; }
confere "de fábrica, no pwm, a forte gira acima da moderada em todo o trecho e chega aos 100% antes dela" \
  'acima "$(roda "$d" pontos forte)" "$(roda "$d" pontos moderada)" && ! acima "$(roda "$d" pontos moderada)" "$(roda "$d" pontos forte)" && [ "$(giro_em "$(roda "$d" pontos forte)" 70)" = 100 ] && [ "$(giro_em "$(roda "$d" pontos moderada)" 70)" != 100 ]'
echo 'ENERGIA_CURVA_DESEMPENHO="original"' >> "$d/meow.conf"
igual "a original escrita por ela no Desempenho continua valendo" "$(roda "$d" estado | grep -c '^ventoinha_desempenho=original$')" 1
saida="$(roda "$d" pontos moderada '35,62:60,75:100' 2>&1)"; rc=$?
igual "o piso do pwm é 40%: 35% de piso é recusado" "$rc $saida" "1 energia: pontos recusados: o piso de giro vai de 40 a 100 (veio 35)"
igual "os 100% chegam até 10 °C antes do limite do mapa (90): a 81 °C é tarde demais, a 80 °C entra" \
  "$(roda "$d" pontos moderada '45,62:60,81:100' 2>&1 | grep -c 'têm de chegar até 80') $(roda "$d" pontos moderada '45,62:60,80:100')" "1 45,62:60,80:100"
echo 'ENERGIA_PONTOS_MODERADA="30,62:60,75:100"' >> "$d/meow.conf"
roda "$d" aplicar > "$T/p.txt" 2>&1; rc=$?
igual "pontos dela abaixo do piso do tipo: o aplicar acusa e a curva gravada é a de fábrica do pwm" \
  "$rc $(grep -c 'FALHOU ventoinha: ENERGIA_PONTOS_MODERADA recusada: o piso de giro vai de 40' "$T/p.txt") $(sed -n 2p "$d/var/ventoinha-curva")" "1 1 pontos=45,62:60,68:80,75:100"
for caso in "chip=it8792:o nome do chip do mapa não é o desta máquina" "caminho=devices/platform/it87.656:o caminho do dispositivo é outro" \
            "limite=quente:o limite não é número" "classe=servidor:a classe não é desktop nem notebook" "feito=:o mapa não diz quando foi provado"; do
  d="$(maquina "torto-$(echo "${caso%%=*}" | tr -dc a-z)")"; mapa "$d"; echo 140 > "$(h3 "$d")/pwm1"
  sed -i "s#^${caso%%=*}=.*#${caso%%:*}#" "$d/var/ventoinha-mapa"
  roda "$d" ventoinha-aqui; rc_aqui=$?
  roda "$d" aplicar > "$T/s1.txt" 2>&1; VOLTAS=3 roda "$d" ventoinha > "$T/s2.txt" 2>&1; roda "$d" ventoinha-devolver > "$T/s3.txt" 2>&1
  igual "${caso#*:}: o mapa não vale, o estado se cala e nada é escrito" \
    "$rc_aqui $(roda "$d" estado | grep -c 'ventoinha\|^curva_') [$(cat "$T/s1.txt" "$T/s2.txt" "$T/s3.txt")] $(canais "$d") $([ -e "$d/var/ventoinha-curva" ] && echo curva)" "1 0 [] 140/1 255/1 "
done
d="$(maquina torto-canal)"; mapa "$d"; echo 255 > "$(h3 "$d")/pwm5"; echo 1 > "$(h3 "$d")/pwm5_enable"
roda "$d" ventoinha-aqui; rc=$?
igual "apareceu um canal que o mapa não conhece: o mapa não vale" "$rc" 1
d="$(maquina torto-papel)"; mapa "$d"; sed -i 's/ ventoinha / bomba /' "$d/var/ventoinha-mapa"
roda "$d" ventoinha-aqui; rc=$?
igual "mapa sem nenhum canal de ventoinha (só bomba e não provado): não há o que comandar, e não há tipo" "$rc $(roda "$d" estado | grep -c 'ventoinha')" "1 0"
d="$(maquina torto-elo)"; mapa "$d"; mv "$d/var/ventoinha-mapa" "$d/var/de-fora"; ln -s de-fora "$d/var/ventoinha-mapa"
roda "$d" ventoinha-aqui; rc=$?
igual "mapa que é link simbólico não é lido" "$rc" 1

printf '\n3. o aplicar grava a curva do perfil, e só quando muda\n'
d="$(maquina aplicar)"; mapa "$d"
roda "$d" aplicar > "$T/a1.txt" 2>&1; rc=$?
igual "equilibrado: grava o nome e os pontos da moderada em ventoinha-curva, e diz uma linha" \
  "$rc [$(cat "$T/a1.txt")] $(curva "$d")" "0 [ventoinha: curva moderada (equilibrado)] curva=moderada pontos=45,62:60,68:80,75:100 escolha=forte,moderada,silenciosa;;;"
touch -d '2000-01-01' "$d/var/ventoinha-curva"
roda "$d" aplicar > "$T/a2.txt" 2>&1; rc=$?
igual "a 2ª passada do aplicar é vazia: não imprime, não regrava e não toca em pwm" \
  "$rc [$(cat "$T/a2.txt")] $([ "$(stat -c %Y "$d/var/ventoinha-curva")" -lt 1000000000 ] && echo intacta) $(canais "$d") $(roda "$d" estado | grep -c 'perfil_solto=nao')" "0 [] intacta 255/1 255/1 1"
igual "o aplicar não escreve em pwm: quem comanda é o laço" "$(canais "$d") $(sentinelas "$d")" "255/1 255/1 77/2 33/0"
cat > "$d/meow.conf" <<'FIM'
ENERGIA_PERFIL_TOMADA="economia"
ENERGIA_PONTOS_SILENCIOSA="40, 60:55,70:75, 78:100"
FIM
roda "$d" aplicar > "$T/a3.txt" 2>&1
igual "economia com os pontos dela: a silenciosa normalizada vai ao arquivo" "$(sed -n '1,2p' "$d/var/ventoinha-curva" | tr '\n' ' ')" "curva=silenciosa pontos=40,60:55,70:75,78:100 "
echo 'ENERGIA_PERFIL_TOMADA="desempenho"' > "$d/meow.conf"; echo 'ENERGIA_CURVA_DESEMPENHO="original"' >> "$d/meow.conf"
roda "$d" aplicar > "$T/a4.txt" 2>&1
igual "com a original escolhida no perfil, o arquivo diz original" "$(curva "$d") $(grep -c 'ventoinha: curva original (desempenho)' "$T/a4.txt")" "curva=original 1"

printf '\n4. o laço: sobe na volta em que a temperatura passa o degrau, pela fonte mais quente\n'
d="$(maquina sobe)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
roteiro "$d" <<'FIM'
50 40 2300
61 50 2300
62 50 2300
50 67 2300
50 68 2300
76 50 2300
FIM
laco "$d"
igual "piso de 45% até 61 °C; 60% na volta dos 62; a fonte mais quente manda (68 no k10temp dá 80%); 100% aos 75" \
  "$RC $(cut -d, -f1 "$d/falso/historia" | tr '\n' ' ')" "0 115 115 153 153 204 255 "
igual "o canal invertido recebe o valor espelhado (255 menos o do normal), volta a volta" "$(cut -d, -f2 "$d/falso/historia" | tr '\n' ' ')" "140 140 102 102 51 0 "
igual "ao sair, cada canal de ventoinha volta ao valor e ao modo do instantâneo, e o PID some" "$(canais "$d") $([ -e "$d/falso/laco-vento" ] && echo laco)" "255/1 255/1 "
igual "canal de bomba e canal não provado terminam com o valor de sentinela intacto" "$(sentinelas "$d")" "77/2 33/0"
igual "o diário do laço diz a curva que entrou, e não uma linha por degrau" "$(grep -c . "$T/laco.txt") $(grep -c '^ventoinha: curva moderada$' "$T/laco.txt")" "2 1"

d="$(maquina forte)"; mapa "$d"; echo 'ENERGIA_PERFIL_TOMADA="desempenho"' > "$d/meow.conf"; echo Performance > "$d/falso/s76"
roda "$d" aplicar > "$T/f.txt" 2>&1
igual "no Desempenho, sem chave, o aplicar grava a forte" "[$(cat "$T/f.txt")] $(sed -n '1,2p' "$d/var/ventoinha-curva" | tr '\n' ' ')" "[ventoinha: curva forte (desempenho)] curva=forte pontos=50,58:65,64:85,70:100 "
roteiro "$d" <<'FIM'
50 45 2300
45 58 2300
64 45 2300
70 45 2300
FIM
laco "$d"
igual "a forte no laço: 50% de piso, 65% aos 58 °C, 85% aos 64 e 100% aos 70, cinco graus antes da moderada" "$(historia "$d") $(canais "$d")" "128,127 166,89 217,38 255,0 255/1 255/1"
echo 'ENERGIA_PONTOS_FORTE="60,55:80,66:100"' >> "$d/meow.conf"; roda "$d" aplicar > /dev/null 2>&1
igual "os pontos dela na forte vão ao arquivo e mudam a escolha" "$(curva "$d")" "curva=forte pontos=60,55:80,66:100 escolha=forte,moderada,silenciosa;60,55:80,66:100;;"
d="$(maquina piso-no-laco)"; mapa "$d"
printf 'curva=silenciosa\npontos=10,62:20,75:100\nescolha=x\n' > "$d/var/ventoinha-curva"
{ vezes 2 "45 45 2300"; vezes 2 "63 45 2300"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "arquivo da curva com giro abaixo do piso (10% e 20%, que o aplicar nunca grava): o laço não gira canal nenhum abaixo de 40%" "$(historia "$d")" "$(tantos 4 102,153)"
d="$(maquina curva-torta)"; mapa "$d"; entrou=0
for torto in 'pontos=45,62:60,68:80,75:100;id' 'pontos=45' 'pontos=' 'pontos=45,62:60,quente:100' 'giro=45,62:100'; do
  echo 140 > "$(h3 "$d")/pwm1"; printf 'curva=moderada\n%s\nescolha=x\n' "$torto" > "$d/var/ventoinha-curva"
  VOLTAS=3 roda "$d" ventoinha > "$T/torto.txt" 2>&1
  [ "$(grep -c '^ventoinha: curva' "$T/torto.txt") $(canais "$d")" = "0 255/1 255/1" ] || entrou=$((entrou + 1))
done
igual "arquivo da curva com os pontos fora da forma (resto depois dos pontos, piso sozinho, vazio, letra, outra chave): a curva não entra e os canais ficam no instantâneo" "$entrou" 0

printf '\n5. desce só depois de 30 s abaixo da volta do degrau\n'
d="$(maquina desce)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ echo "76 50 2300"; vezes 16 "66 50 2300"; vezes 10 "60 50 2300"; echo "63 50 2300"; vezes 16 "60 50 2300"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "a 66 °C (a volta dos 100% é 68) fica em 100% por 15 voltas de 2 s e desce a 80% na 16ª; a 60 °C, um repique a 63 °C zera a contagem, e só 30 s seguidos descem a 60%" \
  "$(historia "$d")" "255,0 $(tantos 15 255,0) 204,51 $(tantos 10 204,51) 204,51 $(tantos 15 204,51) 153,102"

printf '\n6. a 5 °C do limite, 100%% seja qual for a curva, e a curva só retorna 15 °C abaixo\n'
d="$(maquina teto)"; mapa "$d"
printf 'curva=silenciosa\npontos=40,62:50,88:100\nescolha=x\n' > "$d/var/ventoinha-curva"
{ echo "70 50 2300"; echo "84 50 2300"; echo "50 85 2300"; vezes 20 "71 50 2300"; vezes 16 "70 50 2300"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "com a silenciosa no ar em 50%: a 84 °C segue a curva; a 85 °C (limite 90) vai a 100%; a 71 °C continua em 100% por 20 voltas; a 70 °C volta à curva, que desce pelos 30 s dela" \
  "$(historia "$d")" "128,127 128,127 255,0 $(tantos 20 255,0) $(tantos 15 255,0) 128,127"
igual "o diário diz quando o calor pediu os 100% e quando a curva voltou" "$(grep -c '100% a 85 °C' "$T/laco.txt") $(grep -c 'de volta à curva silenciosa a 70 °C' "$T/laco.txt")" "1 1"
d="$(maquina teto-do-mapa)"; mapa "$d"; sed -i 's/^limite=.*/limite=100/' "$d/var/ventoinha-mapa"
igual "o limite é o do mapa desta máquina, não um número fixo: com limite 100, os 100% dos pontos chegam até 90 °C" \
  "$(roda "$d" pontos moderada '45,62:60,90:100') $(roda "$d" pontos moderada '45,62:60,91:100' 2>&1 | grep -c 'têm de chegar até 90')" "45,62:60,90:100 1"
printf 'curva=silenciosa\npontos=40,62:50,90:100\nescolha=x\n' > "$d/var/ventoinha-curva"
{ echo "70 50 2300"; echo "85 50 2300"; echo "89 50 2300"; echo "50 95 2300"; vezes 3 "81 50 2300"; vezes 16 "80 50 2300"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "com limite 100 no mapa: a 85 e a 89 °C segue a curva; os 100% do calor entram a 95 °C; a 81 °C continuam; a curva só retorna a 80 °C" \
  "$(historia "$d") $(grep -c '100% a 95 °C' "$T/laco.txt") $(grep -c 'de volta à curva silenciosa a 80 °C' "$T/laco.txt")" "$(tantos 3 128,127) $(tantos 4 255,0) $(tantos 15 255,0) 128,127 1 1"

printf '\n7. tacômetro provado abaixo de 200 RPM: instantâneo de volta e curva recusada\n'
d="$(maquina taco)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ vezes 5 "45 45 0"; vezes 7 "45 45 2300"; vezes 3 "45 45 150"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "a ventoinha parada na hora em que o laço assume não é julgada antes de acomodar; a 150 RPM com o giro em 45%, o instantâneo volta na mesma volta" \
  "$(historia "$d")" "$(tantos 12 115,140) $(tantos 3 255,255)"
igual "a recusa fica gravada com o boot e a escolha, a curva no arquivo vira original e o laço diz o motivo" \
  "$(sed -n 1p "$d/var/ventoinha-recusa") $(recusa "$d") $(curva "$d") $(grep -c 'FALHOU ventoinha: o tacômetro fan1 leu 150 RPM' "$T/laco.txt")" \
  "boot-1 forte,moderada,silenciosa;;; tacometro curva=original 1"
cp "$d/var/ventoinha-recusa" "$T/recusa.guardada"
roda "$d" aplicar > "$T/r1.txt" 2>&1; rc=$?
roda "$d" aplicar > "$T/r2.txt" 2>&1
igual "o aplicar seguinte acusa e não rearma, e o de depois também" \
  "$rc $(grep -c 'FALHOU ventoinha: curva recusada' "$T/r1.txt") $(grep -c 'FALHOU ventoinha: curva recusada' "$T/r2.txt") $(curva "$d") $(grep -c 'ventoinha: curva' "$T/r1.txt" "$T/r2.txt" | tr '\n' ' ')" \
  "1 1 1 curva=original $T/r1.txt:1 $T/r2.txt:1 "
igual "o estado diz que a curva está recusada e por quê, sem linha que comece por ventoinha_" "$(roda "$d" estado | grep 'recusa\|^ventoinha=' | tr '\n' ' ')" "ventoinha=original controle_ventoinha_recusa=tacometro "
echo boot-2 > "$d/boot"
roda "$d" aplicar > "$T/r3.txt" 2>&1; rc=$?
igual "no boot seguinte a recusa não vale mais: a curva volta ao arquivo e a recusa some" \
  "$rc [$(cat "$T/r3.txt")] $(sed -n 1p "$d/var/ventoinha-curva") $([ -e "$d/var/ventoinha-recusa" ] && echo recusa)" "0 [ventoinha: curva moderada (equilibrado)] curva=moderada "
sed '1s/^boot-1/boot-2/' "$T/recusa.guardada" > "$d/var/ventoinha-recusa"; echo "curva=original" > "$d/var/ventoinha-curva"
roda "$d" aplicar > "$T/r4.txt" 2>&1; rc=$?
igual "no mesmo boot, trocar de tomada ou de perfil não rearma" "$rc $(curva "$d")" "1 curva=original"
echo 'ENERGIA_CURVA_ECONOMIA="moderada"' >> "$d/meow.conf"
roda "$d" aplicar > "$T/r5.txt" 2>&1; rc=$?
igual "uma escolha nova dela no «meow ventoinhas» rearma no mesmo boot" "$rc $(sed -n 1p "$d/var/ventoinha-curva") $([ -e "$d/var/ventoinha-recusa" ] && echo recusa)" "0 curva=moderada "

printf '\n8. leitura de temperatura vazia ou que não é número: instantâneo de volta\n'
for ruim in vazio lixo; do
  d="$(maquina "temp-$ruim")"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
  { vezes 3 "45 45 2300"; echo "45 $ruim 2300"; echo "45 45 2300"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
  laco "$d"
  igual "uma fonte veio com «$ruim»: o instantâneo volta na mesma volta, a recusa é gravada e o aplicar acusa" \
    "$(historia "$d") $(recusa "$d") $(curva "$d") $(roda "$d" aplicar 2>&1 | grep -c 'FALHOU ventoinha: curva recusada, a leitura de temperatura')" "$(tantos 3 115,140) 255,255 255,255 temperatura curva=original 1"
done
d="$(maquina fonte-some)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ vezes 3 "45 45 2300"; echo "45 45 2300 fonte-some"; echo "45 45 2300"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "o hwmon de uma fonte some com o laço de pé (o sensor saiu do ar): o instantâneo volta do mesmo jeito, porque devolver só pede os canais do mapa, e a recusa é gravada" \
  "$(sed -n '1,2p;4,5p' "$d/falso/historia" | tr '\n' ' ')$(recusa "$d") $(curva "$d") $(grep -c 'de volta ao original da máquina' "$T/laco.txt")" "115,140 115,140 255,255 255,255 temperatura curva=original 1"
echo 115 > "$(h3 "$d")/pwm1"; echo 140 > "$(h3 "$d")/pwm2"; echo 99999999 > "$d/falso/laco-vento"
roda "$d" ventoinha-devolver > /dev/null 2>&1; roda "$d" ventoinha-aqui; rc=$?
igual "sem a fonte o mapa não vale para comandar (não há tipo), mas o ventoinha-devolver (o ExecStopPost) ainda devolve o instantâneo, sem tocar em bomba nem em não provado" \
  "$rc $(roda "$d" estado | grep -c 'ventoinha') $(canais "$d") $(sentinelas "$d")" "1 0 255/1 255/1 77/2 33/0"
echo 115 > "$(h3 "$d")/pwm1"; roda "$d" ventoinha-original > /dev/null 2>&1
igual "e o ventoinha-original (o desinstalar) também devolve antes de apagar o mapa" "$(canais "$d") $(ls "$d/var" | grep -c ventoinha)" "255/1 255/1 0"

printf '\n9. o chip muda com o laço de pé: o laço para e não escreve no que não é o do mapa\n'
d="$(maquina chip)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ vezes 2 "45 45 2300"; echo "45 45 2300 chip"; vezes 2 "70 70 2300"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "o nome do chip mudou no meio: nenhum valor novo, nem o do instantâneo nem o do degrau seguinte, e a recusa diz mapa" \
  "$(historia "$d") $(recusa "$d") $(canais "$d")" "$(tantos 5 115,140) mapa 115/1 140/1"
d="$(maquina renumera)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ vezes 2 "45 45 2300"; echo "45 45 2300 renumera"; vezes 2 "70 70 2300"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
H7="$d/sys/class/hwmon/hwmon7"
igual "o hwmon do chip muda de número com o laço de pé (o módulo foi recarregado): a curva é recusada (mapa) e o instantâneo volta ao chip do mapa, no número em que ele está agora; bomba e não provado ficam como estão" \
  "$(recusa "$d") $(grep -c 'FALHOU ventoinha: o chip ou os canais' "$T/laco.txt") $(cat "$H7/pwm1")/$(cat "$H7/pwm1_enable") $(cat "$H7/pwm2")/$(cat "$H7/pwm2_enable") $(cat "$H7/pwm3")/$(cat "$H7/pwm3_enable") $(cat "$H7/pwm4")/$(cat "$H7/pwm4_enable") $(grep -c '^ventoinha: curva' "$T/laco.txt")" \
  "mapa 1 255/1 255/1 77/2 33/0 1"

d="$(maquina mapa-some)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ vezes 2 "45 45 2300"; echo "45 45 2300 mapa-some"; vezes 2 "70 70 2300"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "o mapa é apagado com o laço de pé: o instantâneo que o laço tinha na memória volta na mesma volta, e ele para de comandar" \
  "$(historia "$d") $(sentinelas "$d")" "$(tantos 2 115,140) $(tantos 3 255,255) 77/2 33/0"
d="$(maquina mapa-novo)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ vezes 2 "45 45 2300"; echo "45 45 2300 mapa-novo"; vezes 2 "45 45 2300"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "o mapa é refeito com o laço de pé e o pwm1 vira bomba: o laço devolve o que comandava, relê o mapa e passa a comandar só o que o mapa novo dá" \
  "$(historia "$d") $(canais "$d")" "$(tantos 2 115,140) $(tantos 3 255,140) 255/1 255/1"

printf '\n10. sinal trocado: o laço para de comandar e o canal fica no valor de mais giro\n'
d="$(maquina sinal)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ vezes 12 "45 45 invertida"; vezes 35 "63 45 invertida"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "o mapa diz normal e a placa responde invertida: ao subir de 45% para 60% o giro cai 17%; o laço prova o instantâneo e o espelho dele no tacômetro e deixa o de mais giro (0, que nesta placa é o máximo)" \
  "$(resumo "$d" 1) | $(canais "$d") | $(cat "$(h3 "$d")/fan1_input")" "115 153 0 255 0 | 0/1 128/1 | 2640"
igual "o canal sem tacômetro, cuja polaridade ninguém confere, fica no meio da escala" "$(resumo "$d" 2)" "140 102 128"
igual "a recusa do sinal vale pelo mapa, não pelo boot, e guarda o valor seguro de cada canal" \
  "$(sed -n '1,2p;4,$p' "$d/var/ventoinha-recusa" | tr '\n' ' ')" "mapa 2026-12-26T10:00 sinal boot=boot-1 canal=pwm1 0 canal=pwm2 128 "
igual "o estado passa a dizer que o mapa pede o criar de novo, e o aplicar acusa sem rearmar" \
  "$(roda "$d" estado | grep -c '^controle_ventoinha_recusa=sinal$') $(roda "$d" aplicar 2>&1 | grep -c 'FALHOU ventoinha: o mapa venceu.*meow ventoinhas criar') $(curva "$d")" "1 1 curva=original"
echo 140 > "$(h3 "$d")/pwm1"; roda "$d" ventoinha-devolver > /dev/null 2>&1
igual "no mesmo boot, o devolver repõe o valor seguro, não o instantâneo" "$(canais "$d")" "0/1 128/1"
echo boot-2 > "$d/boot"; echo 255 > "$(h3 "$d")/pwm1"; echo 255 > "$(h3 "$d")/pwm2"
roda "$d" ventoinha-devolver > /dev/null 2>&1; roda "$d" aplicar > "$T/s.txt" 2>&1; rc=$?
igual "em outro boot a polaridade é desconhecida: nada se escreve, e a recusa segue até o mapa ser refeito" "$rc $(canais "$d") $(recusa "$d")" "1 255/1 255/1 sinal"
sed -i 's/^feito=.*/feito=2026-12-27T09:00/' "$d/var/ventoinha-mapa"
roda "$d" aplicar > "$T/s.txt" 2>&1; rc=$?
igual "com o mapa refeito, a recusa do sinal cai e a curva volta" "$rc $(sed -n 1p "$d/var/ventoinha-curva") $([ -e "$d/var/ventoinha-recusa" ] && echo recusa)" "0 curva=moderada "
d="$(maquina sinal-ao-contrario)"; mapa "$d" invertido; roda "$d" aplicar > /dev/null 2>&1
{ vezes 12 "45 45 direita"; vezes 35 "63 45 direita"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "o contrário: o mapa diz invertido e a placa responde direita; fica o instantâneo (255), conferido no tacômetro" \
  "$(resumo "$d" 1) | $(canais "$d") | $(recusa "$d")" "140 102 255 0 255 | 255/1 128/1 | sinal"
d="$(maquina sinal-ao-descer)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ vezes 12 "70 45 invertida"; vezes 55 "60 45 invertida"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "ou ao descer: a curva baixa de 80% para 60% e o giro sobe 40%; o mesmo veredito, e o canal fica no de mais giro" \
  "$(resumo "$d" 1) | $(canais "$d") | $(recusa "$d")" "204 153 0 255 0 | 0/1 128/1 | sinal"
d="$(maquina sinal-certo)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ vezes 12 "45 45 direita"; vezes 14 "63 45 direita"; vezes 30 "45 45 direita"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "com o sinal do mapa certo, subir e descer não acusa nada" "$(resumo "$d" 1) [$(recusa "$d")] $(curva "$d" | cut -d' ' -f1)" "115 153 115 [] curva=moderada"
for corte in "24:115 153 0" "34:115 153 0 255"; do
  d="$(maquina "sinal-corte-${corte%%:*}")"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
  { vezes 12 "45 45 2300"; vezes 10 "63 45 2300"; vezes 30 "63 45 1500"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
  VOLTAS="${corte%%:*}"; laco "$d"
  igual "o laço sai na volta ${corte%%:*}, no meio da conferência do sinal (o mapa estava certo e foi o giro que caiu): nenhum canal fica no extremo que ninguém conferiu, que nesta placa é a ventoinha parada; ficam todos no meio da escala" \
    "$(resumo "$d" 1) | $(canais "$d") | $(sed -n '2p;4,$p' "$d/var/ventoinha-recusa" | tr '\n' ' ')" "${corte#*:} | 128/1 128/1 | sinal boot=boot-1 canal=pwm1 128 canal=pwm2 128 "
  echo 0 > "$(h3 "$d")/pwm1"; roda "$d" ventoinha-devolver > /dev/null 2>&1
  igual "e o ventoinha-devolver de depois (volta ${corte%%:*}) repõe o meio da escala, não o extremo" "$(canais "$d")" "128/1 128/1"
done

printf '\n11. o laço para na hora e devolve; o devolver cobre o laço que morreu sem trap\n'
d="$(maquina parar)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
PAUSA=30 roda "$d" ventoinha > /dev/null 2>&1 &
espera '[ -s "$d/falso/laco-vento" ] && [ "$(pwm "$d" pwm1)" = 115 ]'
igual "com o laço de pé, o estado diz a curva no ar" "$(canais "$d") $(roda "$d" estado | grep '^ventoinha=')" "115/1 140/1 ventoinha=moderada"
pid="$(cat "$d/falso/laco-vento")"; antes="$(date +%s%N)"
kill -TERM "$pid"; espera '! kill -0 "$pid" 2>/dev/null'; ms=$(( ($(date +%s%N) - antes) / 1000000 ))
igual "o TERM (a unidade parando) sai na hora, no meio da pausa de 30 s, devolve o instantâneo e apaga o PID" \
  "$(canais "$d") $([ -e "$d/falso/laco-vento" ] && echo laco) $([ "$ms" -lt 3000 ] && echo rapido)" "255/1 255/1  rapido"
echo 115 > "$(h3 "$d")/pwm1"; echo 140 > "$(h3 "$d")/pwm2"; echo 99999999 > "$d/falso/laco-vento"
roda "$d" ventoinha-devolver > "$T/dev.txt" 2>&1; rc=$?
igual "o ventoinha-devolver (o ExecStopPost) devolve o instantâneo e apaga o PID se o laço morreu sem trap; bomba e não provado ficam como estão" \
  "$rc $(canais "$d") $(sentinelas "$d") $([ -e "$d/falso/laco-vento" ] && echo laco)" "0 255/1 255/1 77/2 33/0 "
FALSO_UID=1000 VOLTAS=1 roda "$d" ventoinha > "$T/sem-root.txt" 2>&1; rc=$?
FALSO_UID=1000 roda "$d" ventoinha-devolver > "$T/sem-root2.txt" 2>&1; rc2=$?
igual "sem root, o laço e o devolver recusam" "$rc $rc2 $(grep -c 'precisa de root' "$T/sem-root.txt" "$T/sem-root2.txt" | tr '\n' ' ')" "1 1 $T/sem-root.txt:1 $T/sem-root2.txt:1 "
d="$(maquina modo-automatico)"; mapa "$d"
sed -i 's/^canal=pwm1 .*/canal=pwm1 fan1_input normal ventoinha 120 2/' "$d/var/ventoinha-mapa"; echo 2 > "$(h3 "$d")/pwm1_enable"; echo 120 > "$(h3 "$d")/pwm1"
roda "$d" aplicar > /dev/null 2>&1
vezes 2 "45 45 2300" > "$T/linhas"; roteiro "$d" < "$T/linhas"; laco "$d"
igual "canal cujo original é o automático do firmware (modo 2): o laço assume em manual e, ao sair, devolve o modo sem escrever valor por cima" \
  "$(resumo "$d" 1) $(sort -u "$d/falso/modos" | tr '\n' ' ')$(pwm "$d" pwm1_enable) $(pwm "$d" pwm1)" "115 1 2 115"

printf '\n12. NBFC e mapa juntos: o nbfc vence e o laço não escreve\n'
d="$(maquina os-dois)"; mapa "$d"; echo 140 > "$(h3 "$d")/pwm1"
printf '#!/bin/bash\necho "nbfc $*" >> "$FALSO/chamadas.log"\n' > "$d/bin/nbfc"
printf '#!/bin/bash\necho "systemctl $*" >> "$FALSO/chamadas.log"\n[ "$*" = "is-active --quiet nbfc_service.service" ]\n' > "$d/bin/systemctl"
chmod 755 "$d/bin/nbfc" "$d/bin/systemctl"; ln -s "$(command -v python3)" "$d/bin/python3"
mkdir -p "$d/nm/etc/nbfc" "$d/nm/usr/share/nbfc/configs"
printf '{"SelectedConfigId": "Note X"}\n' > "$d/nm/etc/nbfc/nbfc.json"
printf '{"NotebookModel": "Note X", "CriticalTemperature": 88, "FanConfigurations": [{"ReadRegister": 19, "WriteRegister": 55, "TemperatureThresholds": []}]}\n' > "$d/nm/usr/share/nbfc/configs/Note X.json"
printf 'ENERGIA_PERFIL_TOMADA="desempenho"\nENERGIA_CURVA_DESEMPENHO="original"\n' > "$d/meow.conf"
roda "$d" ventoinha-aqui; rc_aqui=$?
VOLTAS=3 roda "$d" ventoinha > "$T/n.txt" 2>&1; rc=$?
roda "$d" aplicar > /dev/null 2>&1; roda "$d" ventoinha-devolver > /dev/null 2>&1
igual "com a config do NBFC e o serviço de pé, ventoinha-aqui diz não, o laço sai sem escrever, o aplicar não grava curva de pwm e o estado diz nbfc, com a original que ela escolheu no Desempenho" \
  "$rc_aqui $rc [$(cat "$T/n.txt")] $(canais "$d") $([ -e "$d/var/ventoinha-curva" ] && echo curva) $(roda "$d" estado | grep '^controle_ventoinha\|^ventoinha_desempenho' | tr '\n' ' ')" \
  "1 0 [] 140/1 255/1  ventoinha_desempenho=original controle_ventoinha=nbfc "

printf '\n13. um vizinho reescreve o canal no meio: o laço corrige\n'
d="$(maquina vizinho)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ vezes 2 "45 45 2300"; echo "45 45 2300 vizinho"; echo "45 45 2300"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "o vizinho põe 255 e o modo 2 no pwm1 com a curva no ar: na volta seguinte o valor e o modo da curva estão de volta" "$(historia "$d") $(sort -u "$d/falso/modos" | tr '\n' ' ')$([ ! -s "$d/var/ventoinha-recusa" ] && echo sem-recusa)" "$(tantos 4 115,140) 1 sem-recusa"
d="$(maquina vizinho-e-taco)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
{ vezes 12 "70 45 2300"; vezes 16 "60 45 2300"; vezes 8 "60 45 1900"; echo "60 45 2700 vizinho"; echo "60 45 2700"; vezes 12 "60 45 1900"; } > "$T/linhas"; roteiro "$d" < "$T/linhas"
laco "$d"
igual "o giro alto que o vizinho causou logo depois de a curva descer não é lido como sinal trocado: a contagem de acomodar recomeça" "[$(recusa "$d")] $(resumo "$d" 1)" "[] 204 153"

printf '\n14. curva no ar e laço morto: o aplicar devolve o instantâneo\n'
d="$(maquina morto)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
echo 115 > "$(h3 "$d")/pwm1"; echo 140 > "$(h3 "$d")/pwm2"; echo $$ > "$d/falso/laco-vento"
igual "o estado acusa o solto sem escrever, e o PID que não é o laço não conta como laço" "$(roda "$d" estado | grep '^perfil_solto=\|^ventoinha=' | tr '\n' ' ')$(canais "$d")" "perfil_solto=sim ventoinha=original 115/1 140/1"
roda "$d" aplicar > "$T/m1.txt" 2>&1; rc=$?
igual "o aplicar devolve o instantâneo, diz uma linha e deixa a curva do perfil gravada para o laço que subir" \
  "$rc [$(cat "$T/m1.txt")] $(canais "$d") $(sentinelas "$d") $(sed -n 1p "$d/var/ventoinha-curva")" "0 [ventoinha: de volta ao original da máquina] 255/1 255/1 77/2 33/0 curva=moderada"
roda "$d" aplicar > "$T/m2.txt" 2>&1
igual "e a passada seguinte é vazia" "[$(cat "$T/m2.txt")] $(roda "$d" estado | grep -c 'perfil_solto=nao')" "[] 1"

printf '\n15. o laço não cria processo por volta\n'
d="$(maquina sem-fork)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
for u in cat grep sed awk head rm mkdir mv; do
  rm "$d/bin/$u"; printf '#!/bin/bash\necho %s >> "$FALSO/execs"\nexec %s "$@"\n' "$u" "$(command -v "$u")" > "$d/bin/$u"; chmod 755 "$d/bin/$u"
done
VOLTAS=2 roda "$d" ventoinha > /dev/null 2>&1; poucas="$(grep -c . "$d/falso/execs")"; : > "$d/falso/execs"
VOLTAS=40 roda "$d" ventoinha > /dev/null 2>&1; muitas="$(grep -c . "$d/falso/execs")"
igual "40 voltas chamam os mesmos programas que 2 (só na partida e na saída)" "$muitas" "$poucas"
corpo="$(sed -n '/^ventoinha() {/,/^}/p' "$ENERGIA" | sed -n '/^  while :; do/,/^  done/p')"
confere "dentro do laço não há \$( nem crase (subshell por volta)" '[ -n "$corpo" ] && ! grep -qE "\\\$\([^(]|\`" <<< "$corpo"' "$corpo"
confere "o laço lê a curva do arquivo que o aplicar grava, nunca o meow.conf" '[ -n "$corpo" ] && ! grep -qE "valor_da_chave|CONF\b" <<< "$corpo"'

printf '\n16. o desinstalar cobre os dois tipos e apaga o mapa e a curva\n'
d="$(maquina tirar)"; mapa "$d"; roda "$d" aplicar > /dev/null 2>&1
echo 115 > "$(h3 "$d")/pwm1"; echo "boot-1 x" > "$d/var/ventoinha-recusa"
roda "$d" ventoinha-original > "$T/t.txt" 2>&1; rc=$?
igual "ventoinha-original devolve o instantâneo e apaga o mapa, a curva e a recusa; depois dele não há mais tipo" \
  "$rc $(canais "$d") $(sentinelas "$d") $(ls "$d/var" | grep -c ventoinha) $(roda "$d" estado | grep -c ventoinha)" "0 255/1 255/1 77/2 33/0 0 0"

printf '\n17. a unidade, o install e os lugares\n'
U="$RAIZ/dados/ponte/meowsystem-energia-ventoinha.service"
confere "a unidade roda o laço do energia.sh instalado, devolve o instantâneo ao parar, sobe de novo só se cair e entra no boot" \
  'grep -qx "Type=simple" "$U" && [ "$(grep -c "^ExecStart=" "$U")" = 1 ] && grep -qx "ExecStart=/usr/local/lib/meowsystem/energia.sh ventoinha" "$U" \
   && grep -qx "ExecStopPost=/usr/local/lib/meowsystem/energia.sh ventoinha-devolver" "$U" && grep -qx "Restart=on-failure" "$U" \
   && grep -qx "WantedBy=multi-user.target" "$U" && grep -qx "NoNewPrivileges=yes" "$U" && ! grep -qE "^(Environment|EnvironmentFile)=|%" "$U"'
confere "o install só liga a unidade onde ventoinha-aqui diz sim, e o PONTE_ROOT=nao e o desinstalador a desligam e a tiram, com o mapa e a curva" \
  'E="$(sed -n "/^etapa_ponte_root() {/,/^}/p" "$RAIZ/install.sh")"; D="$RAIZ/scripts/lib/desinstalar.sh"; grep -q "ventoinha-aqui" <<< "$E" && grep -q "enable --now meowsystem-energia-ventoinha.service" <<< "$E" \
   && grep -q "meowsystem-energia-turbo.service meowsystem-energia-ventoinha.service" <<< "$E" && grep -q "/var/lib/meowsystem/ventoinha-mapa" <<< "$E" \
   && grep -q "meowsystem-energia-turbo.service meowsystem-energia-ventoinha.service" "$D" && grep -q "ventoinha-original" "$D" && grep -q "/var/lib/meowsystem/ventoinha-mapa" "$D"'
confere "a prova está no runner" 'grep -qx "  energia-ventoinha.sh" "$RAIZ/tests/todos.sh"'
confere "a ajuda do meow e o exemplo não dizem mais que a curva é só do NBFC" \
  '! grep -q "onde o NBFC" "$RAIZ/meow.conf.exemplo" && ! grep -q "onde o NBFC comanda" "$RAIZ/scripts/meow"'

printf '\n18. a porta do Acer: a máscara só entra provada, com os três bits\n'
d="$(maquina acer)"
mkdir -p "$d/sys/class/dmi/id" "$d/sys/bus/wmi/devices" "$d/sys/module/acer_wmi/parameters" "$d/nm/etc/modprobe.d"
echo Acer > "$d/sys/class/dmi/id/sys_vendor"; : > "$d/sys/bus/wmi/devices/7A4DDFE7-5B5D-40B4-8595-4408E0CC7F56"
echo N > "$d/sys/module/acer_wmi/parameters/predator_v4"; echo -1 > "$d/sys/module/acer_wmi/parameters/force_caps"
OPCAO="$d/nm/etc/modprobe.d/meowsystem-acer-wmi.conf"
mascara() { echo "ENERGIA_ACER_PWM=\"$1\"" > "$d/meow.conf"; roda "$d" acer-pwm 2>&1; }
igual "sem a chave e com nao, não há máscara" "[$(: > "$d/meow.conf"; roda "$d" acer-pwm)] [$(mascara nao)]" "[] []"
igual "a máscara provada no portátil (0x1c26) passa, em maiúscula também" "$(mascara 0x1c26) $(mascara 0x1C26)" "0x1c26 0x1C26"
for ruim in 0x0c26 0x1426 0x1826 0x1c2g 1c26 0x 0x1c2600 0x101c26 7206 '$(id)' '0x1c26;id' sim; do
  igual "máscara recusada ($ruim): sem o bit 0x1000, o 0x800 ou o 0x400, ou que não é 0x e até cinco dígitos" "[$(mascara "$ruim")]" "[]"
done
echo "options acer_wmi predator_v4=1" > "$OPCAO"
igual "chave nao: a linha de hoje é a esperada" "[$(mascara nao > /dev/null; roda "$d" estado | grep '^acer')]" "[]"
igual "máscara válida e a linha de hoje no arquivo: o estado acusa a opção" "$(mascara 0x1c26 > /dev/null; roda "$d" estado | grep '^acer')" "acer_opcao=falta"
echo "options acer_wmi predator_v4=1 force_caps=0x1c26" > "$OPCAO"
igual "com a linha do force_caps no arquivo, nada falta" "[$(roda "$d" estado | grep '^acer')]" "[]"
igual "a chave volta a nao e a linha com force_caps sobrou: o estado acusa, para o acer-instalar devolver a de hoje" "$(mascara nao > /dev/null; roda "$d" estado | grep '^acer')" "acer_opcao=falta"
rm "$d/sys/module/acer_wmi/parameters/force_caps"; echo "options acer_wmi predator_v4=1" > "$OPCAO"
igual "módulo sem o parâmetro force_caps: a máscara não é cobrada, vale a linha de hoje" "[$(mascara 0x1c26 > /dev/null; roda "$d" estado | grep '^acer')]" "[]"
confere "ENERGIA_ACER_PWM está no exemplo com nao de fábrica, no contrato das etapas, nos lugares do painel e na ajuda da etapa" \
  'grep -qE "^ENERGIA_ACER_PWM=\"nao\" +# " "$RAIZ/meow.conf.exemplo" && grep -qP "^ENERGIA_ACER_PWM\tenergia\tsim$" "$RAIZ/dados/contratos/chave-etapa.tsv" \
   && grep -q "c: \"ENERGIA_ACER_PWM\", r: \"$(grep -B3 "^ENERGIA_ACER_PWM=" "$RAIZ/meow.conf.exemplo" | sed -n "s/^# @ //p")\"" "$RAIZ/scripts/app/pagina/lugares.js" \
   && bash "$RAIZ/scripts/energia_etapa.sh" --help | grep -q ENERGIA_ACER_PWM'
confere "a ponte escreve a linha com force_caps só com a máscara conferida de novo lá dentro, e nunca recarrega o módulo" \
  'P="$(sed -n "/^acer_tem_caps() {/,/^acer-instalar)/p;/^acer-instalar)/,/;;/p" "$RAIZ/scripts/ponte_root.sh")"; grep -q "force_caps=" <<< "$P" && grep -q "0x1C00" <<< "$P" && ! grep -qE "modprobe -r|rmmod|modprobe acer_wmi" "$RAIZ/scripts/ponte_root.sh"'

printf '\n'
if [ "$falhas" -gt 0 ]; then printf 'energia-ventoinha: %s falha(s)\n' "$falhas"; exit 1; fi
printf 'energia-ventoinha: tudo verde\n'
