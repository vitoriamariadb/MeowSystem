#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
falhas=0
ok()    { printf 'ok: %s\n' "$1"; }
falha() { printf 'FALHOU: %s\n' "$1" >&2; [ -n "${2:-}" ] && printf '%s\n' "$2" >&2; falhas=$((falhas+1)); }

T="$(mktemp -d)" || exit 2
trap 'rm -rf "$T"' EXIT
CASA="$T/casa"; ESTADO="$CASA/.local/state/meowsystem"
FALSA="$T/raiz"; CHAMADAS="$T/chamadas"
APPS="$CASA/.steam/steam/steamapps"; OUTRA="$T/disco/SteamLibrary"
mkdir -p "$ESTADO" "$CASA/.config/meow" "$FALSA/scripts" "$APPS" "$OUTRA/steamapps"
cp "$RAIZ/scripts/steam_conjunto.sh" "$FALSA/scripts/"
cat > "$FALSA/scripts/jogos_steam.sh" <<FIM
#!/bin/sh
echo jogos_steam >> "$CHAMADAS"
exit "\${JOGOS_RC:-0}"
FIM
chmod 755 "$FALSA/scripts/jogos_steam.sh" "$FALSA/scripts/steam_conjunto.sh"
printf '%s' "$FALSA" > "$ESTADO/raiz"
: > "$CASA/.config/meow/meow.conf"
printf '"libraryfolders"\n{\n\t"0"\n\t{\n\t\t"path"\t\t"%s"\n\t}\n\t"1"\n\t{\n\t\t"path"\t\t"%s"\n\t}\n}\n' \
  "$CASA/.steam/steam" "$OUTRA" > "$APPS/libraryfolders.vdf"

manifesto() {
  printf '"AppState"\n{\n\t"appid"\t\t"%s"\n\t"name"\t\t"Jogo %s"\n\t"StateFlags"\t\t"%s"\n\t"LastPlayed"\t\t"%s"\n}\n' \
    "$2" "$2" "$3" "$(date +%s%N)" > "$1/steamapps/appmanifest_$2.acf"
}
manifesto "$CASA/.steam/steam" 228980 4
manifesto "$CASA/.steam/steam" 1912410 4
manifesto "$OUTRA" 2129530 4

P="$RAIZ/dados/systemd/meow-steam.path"
S="$RAIZ/dados/systemd/meow-steam.service"

sem_prefixo() { sed "s|^/bin/sh -c '||; s|'\$||"; }
amb() {
  env -i PATH="/usr/bin:/bin" HOME="$CASA" LANG=C.UTF-8 NO_COLOR=1 JOGOS_RC="${JOGOS_RC:-0}" sh -c "$1" 2>&1
}
servico() {
  local c
  while IFS= read -r c; do
    amb "$(printf '%s\n' "$c" | sem_prefixo)" >/dev/null || return 9
  done < <(sed -n 's/^ExecCondition=//p' "$S" | sed "s|%h|$CASA|g")
  amb "$(sed -n 's/^ExecStart=//p' "$S" | head -n 1 | sed "s|%h|$CASA|g")"
}
chamou() { [ -f "$CHAMADAS" ] && [ "$(wc -l < "$CHAMADAS")" -gt 0 ]; }
zerar() { rm -f "$CHAMADAS"; }

zerar; servico >/dev/null; rc=$?
chamou && [ "$rc" = 0 ] && [ -s "$ESTADO/steam-conjunto" ] \
  && ok "primeira volta, sem lista guardada: chama o jogos_steam.sh e guarda os jogos que viu" \
  || falha "a primeira volta não chamou o jogos_steam.sh ou não guardou a lista (rc=$rc)"
grep -qx '2129530 pronto' "$ESTADO/steam-conjunto" 2>/dev/null \
  && ok "a lista guardada inclui o jogo da biblioteca do outro disco (libraryfolders.vdf)" \
  || falha "a lista guardada esqueceu a biblioteca do libraryfolders.vdf" "$(cat "$ESTADO/steam-conjunto" 2>/dev/null)"

marco="$(stat -c '%Y.%y' "$ESTADO/steam-conjunto")"; antes="$(ls -A "$ESTADO")"
sleep 1.1
manifesto "$CASA/.steam/steam" 1912410 4
manifesto "$OUTRA" 2129530 1030
zerar
inicio="$(date +%s%N)"; servico >/dev/null; rc=$?; fim="$(date +%s%N)"
ms=$(( (fim - inicio) / 1000000 ))
[ "$rc" = 9 ] && ! chamou \
  && ok "manifesto regravado com os mesmos jogos (jogou, LastPlayed novo, atualização na fila): o serviço sai sem chamar o jogos_steam.sh, em ${ms} ms" \
  || falha "manifesto regravado com os mesmos jogos chamou o jogos_steam.sh (rc=$rc)"
[ "$ms" -lt 2000 ] \
  && ok "a saída barata leva ${ms} ms, antes do sleep 45" \
  || falha "a saída barata levou ${ms} ms"
[ "$marco" = "$(stat -c '%Y.%y' "$ESTADO/steam-conjunto")" ] && [ "$antes" = "$(ls -A "$ESTADO")" ] \
  && ok "e não toca em nada no estado" \
  || falha "a saída barata escreveu no estado"

rm -f "$CASA/.steam/steam/steamapps/appmanifest_1912410.acf"
zerar; servico >/dev/null; rc=$?
chamou && [ "$rc" = 0 ] && ! grep -q '^1912410 ' "$ESTADO/steam-conjunto" \
  && ok "manifesto removido (jogo desinstalado): chama o jogos_steam.sh e guarda a lista nova" \
  || falha "manifesto removido não chamou o jogos_steam.sh (rc=$rc)"
zerar; servico >/dev/null; rc=$?
[ "$rc" = 9 ] && ! chamou \
  && ok "o disparo seguinte, com a mesma lista, sai sem chamar" \
  || falha "depois de guardar a lista nova o serviço chamou de novo (rc=$rc)"

manifesto "$OUTRA" 1145350 1026
zerar; servico >/dev/null; rc=$?
chamou && [ "$rc" = 0 ] \
  && ok "jogo novo começando a baixar: chama (o atalho entra)" \
  || falha "jogo novo não chamou o jogos_steam.sh (rc=$rc)"
manifesto "$OUTRA" 1145350 1026
zerar; servico >/dev/null; rc=$?
[ "$rc" = 9 ] && ! chamou \
  && ok "o manifesto do download regravado a cada progresso sai sem chamar" \
  || falha "o progresso do download chamou o jogos_steam.sh (rc=$rc)"
manifesto "$OUTRA" 1145350 4
zerar; servico >/dev/null; rc=$?
chamou && [ "$rc" = 0 ] \
  && ok "download terminou: chama de novo (a arte do ícone já chegou)" \
  || falha "o fim do download não chamou o jogos_steam.sh (rc=$rc)"

rm -f "$OUTRA/steamapps/appmanifest_2129530.acf"
zerar; JOGOS_RC=2 servico >/dev/null; rc=$?
chamou && [ "$rc" = 2 ] && grep -q '^2129530 ' "$ESTADO/steam-conjunto" \
  && ok "jogos_steam.sh que erra (2) não guarda a lista" \
  || falha "o erro do jogos_steam.sh guardou a lista (rc=$rc)"
zerar; servico >/dev/null; rc=$?
chamou && [ "$rc" = 0 ] \
  && ok "e o disparo seguinte tenta de novo" \
  || falha "depois do erro o disparo seguinte não tentou (rc=$rc)"

rm -f "$FALSA/scripts/steam_conjunto.sh"
zerar; servico >/dev/null; rc=$?
chamou && [ "$rc" = 0 ] \
  && ok "raiz sem o steam_conjunto.sh: o serviço cai no jogos_steam.sh de sempre" \
  || falha "raiz sem o steam_conjunto.sh travou o vigia (rc=$rc)"

printf 'STEAM_VIGIA="nao"\n' > "$CASA/.config/meow/meow.conf"
zerar; servico >/dev/null; rc=$?
[ "$rc" = 9 ] && ! chamou \
  && ok "com STEAM_VIGIA=\"nao\" o serviço nem roda" \
  || falha "o serviço rodou com STEAM_VIGIA=nao (rc=$rc)"

segundos() {
  case "$1" in
    *min) echo $(( ${1%min} * 60 )) ;;
    *s)   echo "${1%s}" ;;
    *[!0-9]*|'') echo 0 ;;
    *)    echo "$1" ;;
  esac
}
SL_INT="$(segundos "$(sed -n 's/^StartLimitIntervalSec=//p' "$S")")"
SL_RAJ="$(sed -n 's/^StartLimitBurst=//p' "$S")"
TL_INT="$(segundos "$(sed -n 's/^TriggerLimitIntervalSec=//p' "$P")")"
TL_RAJ="$(sed -n 's/^TriggerLimitBurst=//p' "$P")"
LACO=6; EVENTOS=3
[ "${SL_INT:-0}" -gt 0 ] && [ "${SL_RAJ:-0}" -gt 0 ] && [ "${TL_INT:-0}" -gt 0 ] && [ "${TL_RAJ:-0}" -gt 0 ] \
  && [ "$(( SL_RAJ / SL_INT ))" -le 5 ] && [ "$(( TL_RAJ / TL_INT ))" -le 5 ] \
  && ok "o path e o serviço têm fusível (${TL_RAJ} disparos em ${TL_INT} s, ${SL_RAJ} partidas em ${SL_INT} s): um laço desembestado para" \
  || falha "falta fusível ou ele é largo demais (TriggerLimit ${TL_RAJ:-?}/${TL_INT:-?} s, StartLimit ${SL_RAJ:-?}/${SL_INT:-?} s)"
partidas=$(( (SL_INT + LACO - 1) / LACO ))
[ "${SL_RAJ:-0}" -ge $(( 2 * partidas )) ] \
  && ok "o laço da Steam (um manifesto a cada ${LACO} s, cada um vira uma partida barata) dá ${partidas} partidas em ${SL_INT} s, no máximo metade do StartLimitBurst=${SL_RAJ}" \
  || falha "o StartLimit (${SL_RAJ:-?} em ${SL_INT:-?} s) estoura com o laço da Steam de ${LACO} s (${partidas} partidas): o meow-steam.path cai FALHO e para de vigiar"
disparos=$(( EVENTOS * ( (TL_INT + LACO - 1) / LACO ) ))
[ "${TL_RAJ:-0}" -ge $(( 2 * disparos )) ] \
  && ok "o mesmo laço (${EVENTOS} eventos de inotify por regravação: CREATE, CLOSE_WRITE e DELETE do .tmp) dá ${disparos} disparos em ${TL_INT} s, no máximo metade do TriggerLimitBurst=${TL_RAJ}" \
  || falha "o TriggerLimit (${TL_RAJ:-?} em ${TL_INT:-?} s) estoura com o laço da Steam (${disparos} disparos): o meow-steam.path cai FALHO e para de vigiar"
grep -qx 'Nice=19' "$S" && grep -qx 'IOSchedulingClass=idle' "$S" \
  && [ "$(sed -n 's/^CPUWeight=//p' "$S")" -le 20 ] 2>/dev/null \
  && ok "o meow-steam.service roda com prioridade baixa (Nice=19, IO ocioso, CPUWeight baixo)" \
  || falha "o meow-steam.service não roda com prioridade baixa"

[ "$falhas" = 0 ] || exit 1
