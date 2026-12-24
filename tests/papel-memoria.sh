#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
T="$(mktemp -d)" || exit 2
trap 'rm -rf "$T"' EXIT
T="$(cd "$T" && pwd -P)"
falhas=0
ok()    { printf '  ok    %s\n' "$1"; }
falha() { printf '  FALHA %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/        /'; falhas=$((falhas + 1)); }
confere() { if (set +o pipefail; eval "$2"); then ok "$1"; else falha "$1" "$(cat "$T/saida" "$T/mortos" 2>/dev/null)"; fi; }

FALSO="$T/falso"; PROC="$T/proc"; CASA="$T/casa"; ESTADO="$CASA/.local/state/meowsystem"
VELHA="1.12.0~1795549960~24.04~54c39c4"; NOVA="1.12.0~1797539427~24.04~a07580f"
SESSAO=5000001; PAPEL=5000002; OUTRO=5000003
EU="$(id -u)"
mkdir -p "$FALSO" "$CASA"

for b in sudo pkexec su pkill killall systemctl systemd-run notify-send busctl; do
  printf '#!/bin/sh\nprintf "%%s\\n" "%s $*" >> "%s/proibidos"\nexit 1\n' "$b" "$T" > "$FALSO/$b"
done
printf '#!/bin/sh\nexit 0\n' > "$FALSO/cosmic-bg"
cat > "$FALSO/dpkg-query" <<FIM
#!/bin/sh
[ -s "$T/versao" ] || exit 1
printf 'installed %s\n' "\$(cat "$T/versao")"
FIM
cat > "$FALSO/pgrep" <<FIM
#!/bin/bash
case " \$* " in
  *" -x cosmic-bg "*)
    achou=1
    for p in "$PROC"/[0-9]*; do
      [ "\$(cat "\$p/comm" 2>/dev/null)" = cosmic-bg ] && { echo "\${p##*/}"; achou=0; }
    done
    exit \$achou ;;
  *" -f "*) grep -E -- "\${*: -1}" "$T/linhas" ;;
  *) exit 1 ;;
esac
FIM
cat > "$FALSO/journalctl" <<FIM
#!/bin/sh
cat "$T/diario" 2>/dev/null
FIM
cat > "$FALSO/kill" <<FIM
#!/bin/bash
echo "\$*" >> "$T/mortos"
pid="\${*: -1}"
[ -d "$PROC/\$pid" ] || exit 1
[ -e "$T/surdo" ] && exit 1
rm -rf "$PROC/\$pid"
[ -e "$T/sem-volta" ] || cp -a "$T/molde-novo" "$PROC/$OUTRO"
exit 0
FIM
chmod 755 "$FALSO"/*

processo() {
  local dir="$1" blocos="$2" troca="$3" dono="${4:-$EU}" i
  mkdir -p "$dir/fd"
  echo cosmic-bg > "$dir/comm"
  printf 'Name:\tcosmic-bg\nPPid:\t%s\nUid:\t%s\t%s\t%s\t%s\nVmRSS:\t  999999 kB\nRssAnon:\t   20480 kB\nRssFile:\t   10240 kB\nRssShmem:\t  969279 kB\nVmSwap:\t  %s kB\n' \
    "$SESSAO" "$dono" "$dono" "$dono" "$dono" "$troca" > "$dir/status"
  printf 'LANG=C\0HOME=%s\0' "$CASA" > "$dir/environ"
  ln -s "$FALSO/cosmic-bg" "$dir/exe"
  ln -s /dev/null "$dir/fd/0"
  for ((i = 1; i <= blocos; i++)); do
    [ -s "$T/blocos/$i/memfd:teste" ] || { mkdir -p "$T/blocos/$i"; head -c 65536 /dev/urandom > "$T/blocos/$i/memfd:teste"; }
    ln -s "$T/blocos/$i/memfd:teste" "$dir/fd/$((i + 10))"
  done
}
cena() {
  rm -rf "$PROC" "$T/molde-novo" "$ESTADO" "$T/surdo" "$T/sem-volta" "$T/diario"
  mkdir -p "$PROC/$SESSAO" "$ESTADO"
  echo cosmic-session > "$PROC/$SESSAO/comm"
  : > "$T/linhas"; : > "$T/mortos"
  echo "$NOVA" > "$T/versao"
  processo "$T/molde-novo" 1 100
  processo "$PROC/$PAPEL" "$@"
}
isolado() {
  env -u XDG_RUNTIME_DIR -u DBUS_SESSION_BUS_ADDRESS PATH="${CAMINHO:-$FALSO:/usr/bin:/bin}" HOME="$CASA" XDG_CONFIG_HOME="$CASA/.config" \
    XDG_STATE_HOME="$CASA/.local/state" MEOW_ESTADO="$ESTADO" MEOW_RAIZ="$RAIZ" NO_COLOR=1 \
    MEOW_PAPEL_PROC="$PROC" MEOW_PAPEL_ESPERA=1 "$@" > "$T/saida" 2>&1
}
roda() { isolado MEOW_CONF="$T/sem.conf" "${@:2}" bash "$RAIZ/scripts/papel_memoria.sh" "$1"; }
doutor() {
  isolado bash -c 'source <(sed "/^despachar \"\\\$@\"\$/d" "$MEOW_RAIZ/scripts/meow"); VERIFICAVEIS=(papelmemoria); cmd_doctor "$@"' _ "$@"
}
ninguem_caiu() { [ ! -s "$T/mortos" ] && [ -d "$PROC/$PAPEL" ]; }
sem_rastro() { [ ! -e "$ESTADO/papel-memoria.dia" ] && [ ! -e "$ESTADO/meow.log" ]; }
mkdir -p "$CASA/.config/meow"; cp "$RAIZ/meow.conf.exemplo" "$CASA/.config/meow/meow.conf"

printf '\n1. a versão instalada\n'
cena 1 0; roda conferir; rc=$?
confere "a versão com a cura e um bloco: ok, sem aviso" '[ "$rc" = 0 ] && grep -q "ok .*1 blocos" "$T/saida" && ! grep -q "!!" "$T/saida"'
echo "$VELHA" > "$T/versao"; roda conferir; rc=$?
confere "a versão de antes da cura: o aviso vem na primeira linha" '[ "$rc" = 0 ] && head -n1 "$T/saida" | grep -q "!! .*54c39c4.*antes da cura"'
doutor
confere "e o doctor o mostra em !!" 'grep -qE "^ *!! +papelmemoria " "$T/saida"'
echo "1.12.1~1799999999~24.04~abcdef0" > "$T/versao"; roda conferir
confere "versão depois da cura: sem aviso" 'grep -q "ok " "$T/saida" && ! grep -q "!!" "$T/saida"'
: > "$T/versao"; roda conferir; rc=$?
confere "versão que não se sabe ler não é acusada" '[ "$rc" = 0 ] && ! grep -q "!!" "$T/saida"'
mkdir "$T/sem-papel"; ln -s /usr/bin/* "$T/sem-papel/"; rm -f "$T/sem-papel/cosmic-bg"
mv "$FALSO/cosmic-bg" "$T/guardado"; CAMINHO="$FALSO:$T/sem-papel" roda conferir; rc=$?
confere "sem cosmic-bg: pula" '[ "$rc" = 3 ] && grep -q -- "-- .*não está instalado" "$T/saida"'
mv "$T/guardado" "$FALSO/cosmic-bg"

printf '\n2. a conta soma o que o monitor do sistema não mostra\n'
cena 16 0; roda conferir; rc=$?
confere "16 blocos de 64 KB e 30 MB do processo: 31 MB, no teto e não acima" '[ "$rc" = 0 ] && grep -q "ok .*16 blocos e 31 MB" "$T/saida"'
ln -s "$T/blocos/1/memfd:teste" "$PROC/$PAPEL/fd/99"; roda conferir; rc=$?
confere "o mesmo bloco aberto duas vezes conta uma" '[ "$rc" = 0 ] && grep -q "16 blocos e 31 MB" "$T/saida"'
cena 1 600000; roda conferir; rc=$?
confere "um bloco e 585 MB na troca: acima do teto" '[ "$rc" = 1 ] && grep -q "~~ .*1 blocos e 616 MB" "$T/saida"'

printf '\n3. 207 blocos: reinicia uma vez, pelo PID, e registra\n'
cena 207 0; roda conferir; rc=$?
confere "o conferir diverge, sem encerrar nem escrever" '[ "$rc" = 1 ] && grep -q "~~ .*207 blocos" "$T/saida" && ninguem_caiu && sem_rastro'
roda aplicar MEOW_DRY_RUN=1; rc=$?
confere "o ensaio do conserto também não" '[ "$rc" = 1 ] && ninguem_caiu && sem_rastro'
roda aplicar; rc=$?
confere "o conserto encerra só o PID do cosmic-bg, com TERM" '[ "$rc" = 1 ] && [ "$(cat "$T/mortos")" = "-TERM $PAPEL" ]'
confere "e confirma que outro abriu" 'grep -q "abriu outro" "$T/saida" && [ -d "$PROC/$OUTRO" ]'
confere "o diário tem hora, versão, blocos, bytes e memória" \
  'grep -qE "^20[0-9-]+T[0-9:]+[^ ]* papel_memoria.sh reiniciou .*a07580f, 207 blocos, 13565952 bytes nos blocos, 42 MB" "$ESTADO/meow.log"'
roda conferir; rc=$?
confere "depois dele, a conferência dá ok" '[ "$rc" = 0 ] && grep -q "ok .*1 blocos" "$T/saida"'
cena 207 0; doutor --consertar; rc=$?
confere "pelo doctor: conserta e sai como consertado" '[ "$rc" = 1 ] && grep -q "consertado" "$T/saida" && [ "$(cat "$T/mortos")" = "-TERM $PAPEL" ]'
cena 207 0; ln -sfn "$FALSO/cosmic-bg (deleted)" "$PROC/$PAPEL/exe"; roda aplicar; rc=$?
confere "aberto antes da atualização: também reinicia, e o diário diz" '[ "$rc" = 1 ] && grep -q "antes da última atualização" "$ESTADO/meow.log"'

printf '\n4. nunca com jogo aberto\n'
cena 207 0; echo '/x/reaper SteamLaunch AppId=10 -- /x/jogo' > "$T/linhas"
roda aplicar; rc=$?
confere "avisa e não encerra" '[ "$rc" = 0 ] && head -n1 "$T/saida" | grep -q "!! .*207 blocos.*há jogo aberto" && ninguem_caiu && sem_rastro'
doutor --consertar
confere "pelo doctor, igual" 'grep -q "há jogo aberto" "$T/saida" && ninguem_caiu'
confere "a pergunta mora num lugar só, e o menu do Arquivos usa a mesma" \
  '[ "$(grep -rlF "SteamLaunch[ ]AppId" "$RAIZ/scripts")" = "$RAIZ/scripts/lib/comum.sh" ] && grep -q "meow_jogo_aberto &&" "$RAIZ/scripts/files_menu.sh"'

printf '\n5. no máximo uma vez por dia\n'
cena 207 0; roda aplicar
rm -rf "${PROC:?}/$OUTRO"; processo "$PROC/$PAPEL" 207 0; : > "$T/mortos"
roda aplicar; rc=$?
confere "o segundo no mesmo dia só avisa" '[ "$rc" = 0 ] && head -n1 "$T/saida" | grep -q "!! .*já reiniciou hoje" && ninguem_caiu'
echo 2026-01-01 > "$ESTADO/papel-memoria.dia"; roda aplicar; rc=$?
confere "noutro dia, reinicia de novo" '[ "$rc" = 1 ] && [ "$(cat "$T/mortos")" = "-TERM $PAPEL" ]'
cena 207 0; mkdir "$ESTADO/papel-memoria.dia"; roda aplicar; rc=$?
confere "sem conseguir marcar o dia, não encerra" '[ "$rc" = 2 ] && ninguem_caiu'

printf '\n6. só o cosmic-bg desta sessão\n'
cena 207 0 "$((EU + 1))"; roda aplicar; rc=$?
confere "de outro dono: nem mede nem encerra" '[ "$rc" = 0 ] && grep -q "nenhum cosmic-bg desta sessão" "$T/saida" && ninguem_caiu'
cena 207 0; ln -sfn /usr/bin/env "$PROC/$PAPEL/exe"; roda aplicar; rc=$?
confere "com outro executável: não encerra" '[ "$rc" = 0 ] && ninguem_caiu'
cena 207 0; echo bash > "$PROC/$SESSAO/comm"; roda aplicar; rc=$?
confere "que o cosmic-session não abriu: não encerra, ninguém o reabriria" '[ "$rc" = 0 ] && ninguem_caiu'
cena 207 0; printf 'HOME=/outra/casa\0' > "$PROC/$PAPEL/environ"; roda aplicar; rc=$?
confere "de outra casa (HOME de teste): não encerra" '[ "$rc" = 0 ] && ninguem_caiu'

printf '\n7. quando não volta\n'
cena 207 0; echo 'sleeping for 900ms before restarting process cosmic-bg (restart 10)' > "$T/diario"; roda aplicar; rc=$?
confere "o cosmic-session já reiniciou demais e demoraria: só avisa" '[ "$rc" = 0 ] && grep -q "!! .*demoraria" "$T/saida" && ninguem_caiu'
cena 207 0; echo 'sleeping for 3ms before restarting process cosmic-bg (restart 0)' > "$T/diario"; roda aplicar; rc=$?
confere "um reinício antigo não impede" '[ "$rc" = 1 ] && [ -s "$T/mortos" ]'
cena 207 0; : > "$T/sem-volta"; roda aplicar; rc=$?
confere "encerrado e sem outro: erro, e o diário registra" '[ "$rc" = 2 ] && grep -q "erro .*não abriu outro" "$T/saida" && grep -q "não abriu outro.*207 blocos" "$ESTADO/meow.log"'
cena 207 0; : > "$T/surdo"; roda aplicar; rc=$?
confere "o encerramento recusado: erro, sem insistir" '[ "$rc" = 2 ] && [ "$(wc -l < "$T/mortos")" = 1 ] && grep -q "não encerrou" "$ESTADO/meow.log"'
printf '\n8. trocar as imagens do carrossel chega ao cosmic-bg que está de pé\n'
cena 1 0
FUNDO="$CASA/.config/cosmic/com.system76.CosmicBackground.Dark/v1"; GIRA="$CASA/acervo/.girando"
NO_AR="$CASA/.local/state/cosmic/com.system76.CosmicBackground/v1/wallpapers"
mkdir -p "$FUNDO" "$CASA/acervo/Minhas" "$(dirname "$NO_AR")"; : > "$NO_AR"
papel() { printf 'P3\n1 1\n255\n10 20 30\n' > "$CASA/acervo/Minhas/$1"; }
carrossel() { isolado MEOW_CONF="$T/sem.conf" MEOW_COSMIC_DIR="$CASA/.config/cosmic" WALLPAPER_BASE="$CASA/acervo" WALLPAPER_NOITE=nao "$@" bash "$RAIZ/scripts/wallpaper.sh" aplicar; }
leitor() {
  local visto="" agora antes=""
  while [ -e "$T/lendo" ]; do
    agora="$(cat "$FUNDO/all" 2>/dev/null)"
    if [ -n "$agora" ] && [ "$agora" = "$antes" ] && [ "$agora" != "$visto" ]; then
      visto="$agora"; ls -1 "$GIRA" > "$T/lista"
      echo "$visto" > "$NO_AR.novo"; mv -f "$NO_AR.novo" "$NO_AR"
    fi
    antes="$agora"; sleep 0.5
  done
}
lido() { local k; for k in $(seq 100); do [ -s "$T/lista" ] && return 0; sleep 0.2; done; return 1; }
lista_em_dia() { [ "$(cat "$T/lista")" = "$(ls -1 "$GIRA")" ]; }
inteira() { grep -q "rotation_frequency: 300," "$FUNDO/all"; }
papel a.png; papel b.png; carrossel
rm -f "$T/lista"; : > "$T/lendo"; leitor & LEITOR=$!
lido; papel c.png; carrossel MEOW_PAPEL_ESPERA=30; sleep 0.5
confere "a imagem nova entra na lista dele, e a configuração volta igual" '[ "$(wc -l < "$T/lista")" = 3 ] && lista_em_dia && inteira && grep -q "cosmic-bg avisado" "$T/saida"'
rm -f "$T/lendo"; wait "$LEITOR"
papel d.png; carrossel
confere "se ele não relê: o aviso, a configuração inteira e a marca para tentar de novo" 'grep -q "!! .*não releu" "$T/saida" && inteira && [ -f "$ESTADO/wallpaper-reler" ]'
carrossel
confere "a passada seguinte, logo depois, não insiste" '! grep -qE "não releu|avisado" "$T/saida"'
touch -d '11 minutes ago' "$ESTADO/wallpaper-reler"; rm -f "$T/lista"; : > "$T/lendo"; leitor & LEITOR=$!
lido; carrossel MEOW_PAPEL_ESPERA=30; sleep 0.5
confere "dez minutos depois tenta de novo, e a marca sai" 'lista_em_dia && inteira && [ ! -e "$ESTADO/wallpaper-reler" ]'
rm -f "$T/lendo"; wait "$LEITOR"
confere "nenhuma cena chamou sudo, pkill nem systemctl" '[ ! -s "$T/proibidos" ]'

[ "$falhas" = 0 ] && printf '\nok: o papel de parede que segura memória é medido e reiniciado uma vez por dia, nunca com jogo aberto, e a troca de imagens chega a ele\n'
exit $((falhas > 0))
