#!/usr/bin/env bash
# ponte_root.sh — o braço root do MeowSystem, e a razão de a senha ser pedida
# UMA vez.
#
# Fonte-de-verdade: MeowSystem/scripts/ponte_root.sh
# Destino:          /usr/local/lib/meowsystem/ponte_root.sh  (0755, root:root)
# Regra:            /etc/sudoers.d/49-meowsystem-ponte       (0440, root:root)
# Quem instala:     install.sh, `etapa_ponte_root` — e é ele que pede a senha
#
# ============================================================================
# DE ONDE ISTO VEIO
# ============================================================================
# Ela, 08/09/2026: *"não conseguimos de alguma forma usar sudo só na instalar e
# criar um perfil naquele conf.d ... aquele que só preciso uma vez e fica lá
# registrado pra sempre? pode alterar o nosso install pra garantir o máximo de
# conforto pro user nesse sentido?"*
#
# O incômodo era real e media-se: `meow doctor --consertar` recusava consertar
# TRÊS itens (`ocultar`, `absolutos`, `lancadorapt`) com a mesma frase — "o
# conserto usa sudo, e o doctor não usa" —, e os três botões de senha do painel
# não tinham como pedir senha nenhuma, porque o painel roda sem terminal. O
# `full-upgrade` de 08/09 derrubou o hook do apt e o auto-reparo ficou olhando.
#
# ============================================================================
# POR QUE UMA PONTE, E NÃO `NOPASSWD` NOS COMANDOS QUE O PROJETO USA
# ============================================================================
# Porque não existe regra estreita para `install`. O que o projeto precisa é
# escrever `.desktop` em `/usr/share/applications`, e a regra
#
#     <usuário> ALL=(root) NOPASSWD: /usr/bin/install -m 644 * *
#
# é `NOPASSWD: ALL` com outro nome: o segundo `*` é qualquer destino, e escrever
# qualquer arquivo como root é ser root. O mesmo vale para `rm`, `cp` e `tee`.
#
# A saída é a que esta máquina JÁ usa para o Bluetooth do Hefesto
# (`/etc/sudoers.d/49-hefesto-bt-ponte`, 22/08/2026): um programa de root que
# implementa um conjunto FECHADO de verbos, com os destinos cravados aqui
# dentro, e uma regra de sudo que libera só ele.
#
# NENHUM VERBO TEM ARGUMENTO, e isso é a parte que fecha a porta. O nome do
# arquivo e o conteúdo entram por STDIN — a mesma disciplina que a ponte do
# Hefesto documenta ("o nome novo do adaptador entra pelo STDIN, não por argv,
# justamente para que não sobre argumento livre a casar"). Com zero argumento,
# a regra de sudo não tem um único curinga, e não há o que forjar.
#
# ============================================================================
# O QUE ESTA PONTE NÃO FAZ, DE PROPÓSITO
# ============================================================================
#   · não se instala nem se atualiza. Trocar o arquivo em `/usr/local/lib` e a
#     regra em `/etc/sudoers.d` continua pedindo a senha, no `install.sh`. Uma
#     ponte que pudesse regravar a si mesma seria uma ponte que qualquer coisa
#     rodando como ela reescreve para fazer outra coisa;
#   · não recebe caminho de origem. Todo destino é literal neste arquivo;
#   · não instala pacote por nome livre e não roda `.deb`. O `atualizar` é
#     `full-upgrade` dos repositórios já configurados, e o `pacotes` (P75,
#     09/10/2026) instala só nomes de uma lista LITERAL aqui dentro — ver o
#     bloco dele;
#   · não apaga nada fora dos dois caminhos do hook de apt e do da completion
#     do zsh, das três chaves de tema do override global do Flatpak que
#     apontam para tema que não existe, e dos pacotes `libreoffice*` do dpkg.
set -euo pipefail
umask 022
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

APLICATIVOS=/usr/share/applications
GREETER_HOME=/var/lib/cosmic-greeter
GREETER_CONF="$GREETER_HOME/.config/cosmic"
GREETER_DONO=cosmic-greeter
HOOK=/etc/apt/apt.conf.d/99-meow-lancador
WRAPPER=/usr/local/sbin/meow-lancador-apt.sh
PERFIL=/usr/local/lib/meowsystem/perfil
RESERVA=/usr/local/lib/meowsystem/reserva
PECAS=/usr/local/lib/meowsystem/reserva-pecas.sha256
COMPLETION=/usr/local/share/zsh/site-functions/_meow
REGRA=/etc/sudoers.d/49-meowsystem-ponte
PONTE=/usr/local/lib/meowsystem/ponte_root.sh
POLKIT=/etc/polkit-1/rules.d/49-meowsystem-ponte-reparo.rules
FLATPAK_GLOBAL=/var/lib/flatpak/overrides/global
LIBRE_REMOVIDOS=/var/lib/meowsystem/libreoffice-removidos
USR_SHARE=/usr/share
SONS_ORIGINAIS=/var/lib/meowsystem/sons
COSMIC_COMP=/usr/bin/cosmic-comp
DPKG_INFO=/var/lib/dpkg/info
SYS_PCI=/sys/bus/pci/devices
ENV_SISTEMA=/etc/environment
ENV_ORIGINAL=/var/lib/meowsystem/environment.original
CHAVE_GPU=COSMIC_RENDER_DEVICE
ENERGIA=/usr/local/lib/meowsystem/energia.sh
ACER_FONTE=/usr/local/lib/meowsystem/acer
ACER_VERSAO=0.1.9f90d75
ACER_SRC="/usr/src/acer-wmi-battery-$ACER_VERSAO"
ACER_JOGO=/etc/modprobe.d/meowsystem-acer-wmi.conf
ACER_CARGA=/etc/modules-load.d/meowsystem-acer-wmi-battery.conf
ACER_OPCAO=/etc/modprobe.d/meowsystem-acer-wmi-battery.conf
ACER_MARCA=/usr/local/lib/meowsystem/acer/instalado-pelo-meow
SYS_WMI=/sys/bus/wmi/devices
SYS_DMI=/sys/class/dmi/id
SYS_BATERIAS=/sys/class/power_supply
SYS_MODULOS=/sys/module
MODULOS=/lib/modules
GUID_JOGO=7A4DDFE7-5B5D-40B4-8595-4408E0CC7F56
GUID_BATERIA=79772EC5-04B1-4BFD-843C-61E7F77B6CC9
ACER_SOMAS="969356465bb3e897ef529ca37889b3b7c5342faf19f49b3a547ddabdba4ed289  acer-wmi-battery.c
76e33b15fcf6198460176c4681cd88090822c85eef55d31ba9dc4b1fedf7399e  Makefile
8177f97513213526df2cf6184d8ff986c675afb514d4e68a404010521b880643  LICENSE
7f69ee16aa3e6124af279e14ea779fa34b973d7a32812b726125c000ec4cffe4  dkms.conf"
CHROME_PACOTE=google-chrome-stable
CHROME_POLICY_DIR=/etc/opt/chrome/policies/managed
CHROME_POLICY="$CHROME_POLICY_DIR/compartilhar-tela.json"
CHROME_POLICY_TEXTO='{
  "ScreenCaptureAllowed": true,
  "VideoCaptureAllowed": true,
  "AudioCaptureAllowed": true
}'

morrer() { printf 'ponte_root: %s\n' "$1" >&2; exit "${2:-2}"; }

anotar() {
  logger -t meowsystem-ponte -p auth.notice -- "$*" 2>/dev/null || true
}

conferir_desktop() {
  local nome="$1"
  case "$nome" in
    *[!A-Za-z0-9._+-]*) morrer "nome com caractere proibido" ;;
    .*|*/*|"")          morrer "nome inválido" ;;
    *.desktop)          ;;
    *)                  morrer "o nome tem de terminar em .desktop" ;;
  esac
  [ "${#nome}" -le 128 ] || morrer "nome comprido demais"
  [ -f "$APLICATIVOS/$nome" ] || morrer "$APLICATIVOS/$nome não existe — esta ponte edita, não cria" 3
}

do_libreoffice() {
  case "$1" in
    libreoffice*|python3-uno|ure|ure-java|uno-libs-private|libuno-*|libunoloader-java) return 0 ;;
  esac
  return 1
}

libreoffice_instalados() {
  dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'libreoffice*' 2>/dev/null \
    | awk '$1 ~ /^.[ic]/ && $2 ~ /^libreoffice/ { print $2 }'
}

som_destino() {
  case "$1" in
    power-plug|power-unplug|battery-caution|complete) printf '%s' "$USR_SHARE/sounds/Pop/stereo/notification/$1.oga" ;;
    power-unplug-battery-low|battery-low)             printf '%s' "$USR_SHARE/sounds/Pop/stereo/alert/$1.oga" ;;
    dialog-warning)                                   printf '%s' "$USR_SHARE/sounds/freedesktop/stereo/dialog-warning.oga" ;;
    *) return 1 ;;
  esac
}

som_evento() {
  local evento
  IFS= read -r evento || morrer "stdin vazio"
  som_destino "$evento" >/dev/null || morrer "evento fora da lista desta ponte: $evento"
  printf '%s' "$evento"
}

da_reserva() {
  local nome="$1" tmp="$2" quer
  [ -d "$RESERVA" ] && [ -f "$PECAS" ] || morrer "a reserva não tem $nome: entra no próximo «Instalar tudo»" 3
  [ "$(wc -l < "$PECAS")" = 3 ] || morrer "a lista da reserva não confere" 4
  quer="$(awk -v n="$nome" 'NF == 2 && $2 == n { print $1 }' "$PECAS")"
  [ "${#quer}" = 64 ] || morrer "a lista da reserva não confere" 4
  cat "$RESERVA/$nome" > "$tmp" 2>/dev/null || morrer "a reserva não tem $nome" 4
  [ "$(sha256sum < "$tmp" | cut -d' ' -f1)" = "$quer" ] || morrer "a reserva não confere com o sha256: $nome" 4
}

gpu_detectar() {
  local dev cls v d b id n=0 primeira="" nvidia=""
  for dev in "$SYS_PCI"/*; do
    [ -r "$dev/class" ] || continue
    cls="$(cat "$dev/class" 2>/dev/null)"
    case "$cls" in 0x0300??|0x0302??) ;; *) continue ;; esac
    compgen -G "$dev/drm/renderD*" >/dev/null || continue
    v="$(cat "$dev/vendor" 2>/dev/null)"; d="$(cat "$dev/device" 2>/dev/null)"
    case "$v:$d" in
      0x[0-9a-f][0-9a-f][0-9a-f][0-9a-f]:0x[0-9a-f][0-9a-f][0-9a-f][0-9a-f]) ;;
      *) continue ;;
    esac
    n=$((n + 1))
    b="$(cat "$dev/boot_vga" 2>/dev/null || true)"
    [ "$b" != 1 ] || continue
    id="$v:$d"
    [ -n "$primeira" ] || primeira="$id"
    if [ "$v" = 0x10de ] && [ -z "$nvidia" ]; then nvidia="$id"; fi
  done
  [ "$n" -ge 2 ] || return 0
  printf '%s' "${nvidia:-$primeira}"
}

gpu_com_linha() {
  local valor="$1"
  if [ "$(grep -c "^$CHAVE_GPU=" "$ENV_SISTEMA" 2>/dev/null || true)" = 1 ] \
     && grep -qxF "$CHAVE_GPU=\"$valor\"" "$ENV_SISTEMA"; then
    return 1
  fi
  { cat "$ENV_SISTEMA" 2>/dev/null || true; } | awk -v k="$CHAVE_GPU" -v v="$valor" '
    index($0, k "=") == 1 { if (!feito) { print k "=\"" v "\""; feito = 1 }; next }
    { print }
    END { if (!feito) print k "=\"" v "\"" }'
}

gpu_sem_linha() {
  [ -f "$ENV_ORIGINAL" ] && [ ! -L "$ENV_ORIGINAL" ] || return 1
  grep -q "^$CHAVE_GPU=" "$ENV_SISTEMA" 2>/dev/null || return 2
  local linha_antes novo
  linha_antes="$(grep -m1 "^$CHAVE_GPU=" "$ENV_ORIGINAL" || true)"
  novo="$(mktemp)"
  awk -v k="$CHAVE_GPU" -v o="$linha_antes" '
    index($0, k "=") == 1 { if (o != "" && !feito) { print o; feito = 1 }; next }
    { print }' "$ENV_SISTEMA" > "$novo"
  if [ "$(cat "$novo")" = "$(cat "$ENV_ORIGINAL")" ]; then cat "$ENV_ORIGINAL"; else cat "$novo"; fi
  rm -f "$novo"
}

acer_da_casa() {
  local v
  v="$(cat "$SYS_DMI/sys_vendor" 2>/dev/null || true)"
  case "${v,,}" in acer*) return 0 ;; esac
  return 1
}

acer_com_wmi() { [ -e "$SYS_WMI/$1" ]; }

acer_tem_predator() {
  [ -e "$SYS_MODULOS/acer_wmi/parameters/predator_v4" ] && return 0
  grep -q '^predator_v4:' <<< "$(modinfo -p acer_wmi 2>/dev/null)"
}

acer_tem_caps() {
  if [ -d "$SYS_MODULOS/acer_wmi" ]; then
    [ -e "$SYS_MODULOS/acer_wmi/parameters/force_caps" ]
    return
  fi
  grep -q '^force_caps:' <<< "$(modinfo -p acer_wmi 2>/dev/null)"
}

acer_linha_do_jogo() {
  local m
  m="$("$ENERGIA" acer-pwm 2>/dev/null || true)"
  if [[ "$m" =~ ^0x[0-9a-fA-F]{1,5}$ ]] && (( (m & 0x1C00) == 0x1C00 )) && acer_tem_caps; then
    printf 'options acer_wmi predator_v4=1 force_caps=%s' "$m"
  else
    printf 'options acer_wmi predator_v4=1'
  fi
}

acer_sem_limite_do_kernel() {
  ! compgen -G "$SYS_BATERIAS/*/charge_control_end_threshold" >/dev/null
}

acer_escrever() {
  local destino="$1" texto="$2" tmp
  [ ! -L "$destino" ] || morrer "link simbólico no destino: $destino"
  [ "$(cat "$destino" 2>/dev/null || true)" != "$texto" ] || return 1
  tmp="$(mktemp)"
  printf '%s\n' "$texto" > "$tmp"
  install -m 644 -o root -g root "$tmp" "$destino" || { rm -f "$tmp"; morrer "não consegui escrever $destino"; }
  rm -f "$tmp"
  printf 'mudou: %s\n' "$destino"
}

acer_fonte_confere() {
  local soma nome
  while read -r soma nome; do
    [ -f "$ACER_FONTE/$nome" ] && [ ! -L "$ACER_FONTE/$nome" ] || morrer "falta $ACER_FONTE/$nome: o «Instalar tudo» a põe" 3
    [ "$(sha256sum < "$ACER_FONTE/$nome" | cut -d' ' -f1)" = "$soma" ] || morrer "a fonte do módulo não confere com o sha256: $nome" 4
  done <<< "$ACER_SOMAS"
}

acer_bateria() {
  local soma nome trava veio=0 novo=0
  command -v dkms >/dev/null 2>&1 || morrer "falta o dkms: a trava de carga do Acer precisa dele" 3
  [ -d "$MODULOS/$(uname -r)/build" ] || morrer "faltam os cabeçalhos do kernel $(uname -r): a trava de carga do Acer precisa deles" 3
  acer_fonte_confere
  while read -r soma nome; do
    cmp -s "$ACER_FONTE/$nome" "$ACER_SRC/$nome" 2>/dev/null && continue
    install -d -m 755 -o root -g root "$ACER_SRC" || morrer "não consegui criar $ACER_SRC"
    install -m 644 -o root -g root "$ACER_FONTE/$nome" "$ACER_SRC/$nome" || morrer "não consegui escrever $ACER_SRC/$nome"
  done <<< "$ACER_SOMAS"
  if ! grep -qE 'added|installed' <<< "$(dkms status -m acer-wmi-battery -v "$ACER_VERSAO" 2>/dev/null)"; then
    dkms add -m acer-wmi-battery -v "$ACER_VERSAO" >&2 || morrer "o dkms não registrou o módulo" 2
    : > "$ACER_MARCA"
    novo=1
  fi
  if ! grep -q installed <<< "$(dkms status -m acer-wmi-battery -v "$ACER_VERSAO" -k "$(uname -r)" 2>/dev/null)"; then
    if ! dkms install -m acer-wmi-battery -v "$ACER_VERSAO" >&2; then
      if [ "$novo" = 1 ]; then
        dkms remove -m acer-wmi-battery -v "$ACER_VERSAO" --all >&2 || true
        rm -rf "$ACER_SRC" "$ACER_MARCA"
      fi
      morrer "o dkms não compilou o módulo; nada dele ficou registrado e o acer_wmi segue como estava" 2
    fi
    printf 'mudou: acer-wmi-battery %s compilado para %s\n' "$ACER_VERSAO" "$(uname -r)"
  fi
  acer_escrever "$ACER_CARGA" "acer-wmi-battery" || true
  trava="$("$ENERGIA" trava 2>/dev/null || echo 80)"
  case "$trava" in
    ''|*[!0-9]*) ;;
    *) if [ "$trava" -lt 100 ]; then acer_escrever "$ACER_OPCAO" "options acer-wmi-battery enable_health_mode=1" || true; fi ;;
  esac
  [ -d /sys/bus/wmi/drivers/acer-wmi-battery ] || modprobe acer-wmi-battery >&2 || veio=1
  [ "$veio" = 0 ] || morrer "o módulo acer-wmi-battery não carregou" 2
}

energia_pronta() {
  [ -f "$ENERGIA" ] && [ ! -L "$ENERGIA" ] && [ -x "$ENERGIA" ] || morrer "a energia não está instalada: o «Instalar tudo» a põe" 3
}

verbo="${1:-}"
[ "$#" -le 1 ] || morrer "esta ponte não aceita argumento — o dado entra por stdin"

case "$verbo" in

desktop)
  IFS= read -r nome || morrer "stdin vazio"
  conferir_desktop "$nome"
  tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
  cat > "$tmp"
  [ -s "$tmp" ] || morrer "conteúdo vazio"
  head -c 4096 "$tmp" | grep '^\[Desktop Entry\]' >/dev/null || morrer "isto não é um .desktop"
  if cmp -s "$tmp" "$APLICATIVOS/$nome"; then exit 0; fi
  install -m 644 -o root -g root "$tmp" "$APLICATIVOS/$nome" || morrer "não consegui escrever"
  anotar "desktop $nome"
  ;;

desktop-banco)
  command -v update-desktop-database >/dev/null 2>&1 || exit 0
  update-desktop-database "$APLICATIVOS" 2>/dev/null || true
  ;;

greeter-ver)
  [ -d "$GREETER_CONF" ] || exit 3
  cd "$GREETER_CONF" || exit 3
  find . -mindepth 1 -type f -printf '%P\n' | sort | while IFS= read -r rel; do
    printf '%s  %s\n' "$(md5sum < "$rel" | cut -d' ' -f1)" "$rel"
  done
  ;;

greeter-aplicar)
  [ -d "$GREETER_HOME" ] || exit 3
  id "$GREETER_DONO" >/dev/null 2>&1 || morrer "o usuário $GREETER_DONO não existe" 3
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  tar -x -C "$tmp" --no-same-owner -f - || morrer "tar recusado: o que chegou pelo stdin não se extrai"
  [ -z "$(find "$tmp" -mindepth 1 -type l -print -quit)" ] || morrer "link simbólico no tar"
  [ -z "$(find "$tmp" -mindepth 1 ! -type f ! -type d -print -quit)" ] || morrer "só arquivo e pasta no tar"
  if ( cd "$tmp" && find . -mindepth 1 -printf '%P\n' ) | grep -E '(^|/)\.\.(/|$)' >/dev/null; then
    morrer "caminho com .. no tar"
  fi
  for alvo in "$GREETER_HOME/.config" "$GREETER_CONF"; do
    [ ! -L "$alvo" ] || morrer "link simbólico no destino: $alvo"
  done
  if [ -d "$GREETER_CONF" ] && [ -n "$(find "$GREETER_CONF" -mindepth 1 -type l -print -quit)" ]; then
    morrer "link simbólico no destino, dentro de $GREETER_CONF"
  fi
  mkdir -p "$GREETER_CONF"
  cp -a "$tmp/." "$GREETER_CONF/"
  chown -R "$GREETER_DONO:$GREETER_DONO" "$GREETER_HOME/.config"
  chmod -R u=rwX,go= "$GREETER_HOME/.config"
  anotar "greeter-aplicar"
  ;;

apt-hook-instalar)
  tmp_w="$(mktemp)"; tmp_h="$(mktemp)"; trap 'rm -f "$tmp_w" "$tmp_h"' EXIT
  da_reserva meow-lancador-apt.sh "$tmp_w"
  da_reserva 99-meow-lancador "$tmp_h"
  if cmp -s "$tmp_w" "$WRAPPER" && cmp -s "$tmp_h" "$HOOK"; then exit 0; fi
  install -m 755 -o root -g root "$tmp_w" "$WRAPPER" || morrer "não consegui instalar o wrapper"
  install -m 644 -o root -g root "$tmp_h" "$HOOK" || morrer "não consegui instalar o hook"
  anotar "apt-hook-instalar da reserva"
  ;;

apt-hook-remover)
  rm -f "$HOOK" "$WRAPPER"
  anotar "apt-hook-remover"
  ;;

completion-instalar)
  [ -d "${COMPLETION%/*}" ] || morrer "${COMPLETION%/*} não existe" 3
  tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
  da_reserva _meow "$tmp"
  if cmp -s "$tmp" "$COMPLETION"; then exit 0; fi
  install -m 644 -o root -g root "$tmp" "$COMPLETION" || morrer "não consegui instalar $COMPLETION"
  anotar "completion-instalar da reserva"
  ;;

completion-remover)
  rm -f "$COMPLETION"
  anotar "completion-remover"
  ;;

flatpak-global-limpar)
  [ -f "$FLATPAK_GLOBAL" ] || exit 0
  lar=""
  [ -r "$PERFIL" ] && lar="$(sed -n 's/^lar=//p' "$PERFIL" | head -n1)"
  case "$lar" in ''|/*) ;; *) morrer "lar inválido no perfil" ;; esac
  tmp="$(mktemp)"; pedidos="$(mktemp)"; pastas="$(mktemp)"; trap 'rm -f "$tmp" "$pedidos" "$pastas"' EXIT
  while IFS= read -r linha || [ -n "${linha:-}" ]; do
    [ -n "$linha" ] || continue
    chave="${linha%%=*}"; valor="${linha#*=}"
    if [ "$chave" = filesystems ]; then
      case "$valor" in xdg-config/gtk-4.0|xdg-data/icons|/usr/share/themes) ;; *) morrer "pasta fora da lista desta ponte: $valor" ;; esac
      printf '%s\n' "$valor" >> "$pastas"
      continue
    fi
    case "$chave" in ICON_THEME|XCURSOR_THEME|GTK_THEME) ;; *) morrer "chave fora da lista desta ponte: $chave" ;; esac
    case "$valor" in ''|.*|*[!A-Za-z0-9._+-]*) morrer "nome de tema inválido" ;; esac
    [ "${#valor}" -le 128 ] || morrer "nome de tema comprido demais"
    grep -qxF -- "$chave=$valor" "$FLATPAK_GLOBAL" || continue
    existe=0
    if [ "$chave" != GTK_THEME ]; then
      for raiz in "$USR_SHARE/icons" "$USR_SHARE/themes" \
                  ${lar:+"$lar/.local/share/icons" "$lar/.local/share/themes" "$lar/.icons" "$lar/.themes"}; do
        [ -d "$raiz/$valor" ] && existe=1
      done
    fi
    [ "$existe" = "1" ] || printf '%s=%s\n' "$chave" "$valor" >> "$pedidos"
  done
  [ -s "$pedidos" ] || [ -s "$pastas" ] || exit 0
  { grep -vxF -f "$pedidos" "$FLATPAK_GLOBAL" || true; } | awk -v pastas="$pastas" '
    BEGIN { while ((getline p < pastas) > 0) tirar[p] = 1 }
    /^filesystems=/ {
      n = split(substr($0, 13), it, ";"); saida = ""
      for (i = 1; i <= n; i++) {
        if (it[i] == "") continue
        b = it[i]; sub(/:.*/, "", b)
        if (!(b in tirar)) saida = saida it[i] ";"
      }
      if (saida != "") print "filesystems=" saida
      next
    }
    { print }' | awk '
    function solta() { if (cab != "" && n > 0) printf "%s", buf; cab = ""; buf = ""; n = 0 }
    /^\[/ { solta(); cab = $0; buf = $0 "\n"; next }
    cab == "" { print; next }
    NF { buf = buf $0 "\n"; n++; next }
    { buf = buf "\n" }
    END { solta() }' > "$tmp"
  if grep -q . "$tmp"; then
    install -m 644 -o root -g root "$tmp" "$FLATPAK_GLOBAL" || morrer "não consegui escrever $FLATPAK_GLOBAL"
  else
    rm -f "$FLATPAK_GLOBAL"
  fi
  anotar "flatpak-global-limpar $(tr '\n' ' ' < "$pedidos") $(tr '\n' ' ' < "$pastas")"
  ;;

libreoffice-remover)
  mapfile -t pacotes < <(libreoffice_instalados)
  [ "${#pacotes[@]}" -gt 0 ] || exit 0
  export DEBIAN_FRONTEND=noninteractive
  simulado="$(apt-get -s purge "${pacotes[@]}" 2>/dev/null)" || morrer "o apt não simulou a remoção"
  mapfile -t saem < <(printf '%s\n' "$simulado" | awk '/^(Purg|Remv) / { sub(/:.*/, "", $2); print $2 }')
  faltam=""
  for p in "${pacotes[@]}"; do
    printf '%s\n' "${saem[@]}" | grep -xF -- "$p" >/dev/null || faltam+="$p "
  done
  [ -z "$faltam" ] || morrer "o plano do apt não tira $faltam: não toco em nada"
  outros=""
  for p in "${saem[@]}"; do do_libreoffice "$p" || outros+="$p "; done
  [ -z "$outros" ] || morrer "o apt tiraria junto o que não é do LibreOffice ($outros): não toco em nada"
  lista="$(printf '%s\n' "${pacotes[@]}" "${saem[@]}" | sort -u)"
  [ -f "$LIBRE_REMOVIDOS" ] && lista="$(printf '%s\n%s\n' "$lista" "$(cat "$LIBRE_REMOVIDOS")" | grep . | sort -u)"
  tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
  printf '%s\n' "$lista" > "$tmp"
  install -d -m 755 -o root -g root "${LIBRE_REMOVIDOS%/*}" || morrer "não consegui criar ${LIBRE_REMOVIDOS%/*}"
  install -m 644 -o root -g root "$tmp" "$LIBRE_REMOVIDOS" || morrer "não consegui gravar $LIBRE_REMOVIDOS"
  anotar "libreoffice-remover ${#saem[@]} pacotes"
  printf '%s\n' "${pacotes[@]}" "${saem[@]}" | sort -u
  apt-get purge -y "${pacotes[@]}" >&2 || exit 2
  ;;

libreoffice-devolver)
  [ -f "$LIBRE_REMOVIDOS" ] && [ ! -L "$LIBRE_REMOVIDOS" ] || morrer "nada removido pelo MeowSystem a devolver" 3
  pedidos=()
  while IFS= read -r nome || [ -n "${nome:-}" ]; do
    [ -n "$nome" ] || continue
    case "$nome" in *[!a-z0-9.+-]*) morrer "nome de pacote inválido" ;; esac
    do_libreoffice "$nome" || morrer "pacote fora do LibreOffice: $nome"
    pedidos+=("$nome")
  done < "$LIBRE_REMOVIDOS"
  [ "${#pedidos[@]}" -gt 0 ] || morrer "a lista do que saiu está vazia"
  export DEBIAN_FRONTEND=noninteractive
  anotar "libreoffice-devolver ${#pedidos[@]} pacotes"
  apt-get install -y --no-install-recommends "${pedidos[@]}" || exit 2
  rm -f "$LIBRE_REMOVIDOS"
  ;;

som)
  evento="$(som_evento)"
  destino="$(som_destino "$evento")"
  [ -f "$destino" ] && [ ! -L "$destino" ] || morrer "$destino não existe — esta ponte troca o som, não cria" 3
  tmp="$(mktemp)"; tmp_o="$(mktemp)"; tmp_s="$(mktemp)"; trap 'rm -f "$tmp" "$tmp_o" "$tmp_s"' EXIT
  head -c 1048577 > "$tmp"
  [ -s "$tmp" ] && [ "$(stat -c %s "$tmp")" -le 1048576 ] || morrer "som vazio ou grande demais"
  [ "$(head -c 4 "$tmp")" = "OggS" ] || morrer "isto não é um Ogg"
  novo="$(sha256sum < "$tmp" | cut -d' ' -f1)"
  atual="$(sha256sum < "$destino" | cut -d' ' -f1)"
  [ "$atual" != "$novo" ] || exit 0
  nosso="$(cat "$SONS_ORIGINAIS/$evento.sha256" 2>/dev/null || true)"
  install -d -m 755 -o root -g root "$SONS_ORIGINAIS" || morrer "não consegui criar $SONS_ORIGINAIS"
  if [ "$atual" != "$nosso" ]; then
    cat "$destino" > "$tmp_o"
    install -m 644 -o root -g root "$tmp_o" "$SONS_ORIGINAIS/$evento.original" || morrer "não consegui guardar o som de fábrica"
  fi
  install -m 644 -o root -g root "$tmp" "$destino" || morrer "não consegui escrever $destino"
  printf '%s\n' "$novo" > "$tmp_s"
  install -m 644 -o root -g root "$tmp_s" "$SONS_ORIGINAIS/$evento.sha256" || morrer "não consegui anotar o som"
  anotar "som $evento"
  ;;

som-padrao)
  evento="$(som_evento)"
  destino="$(som_destino "$evento")"
  original="$SONS_ORIGINAIS/$evento.original"
  [ -f "$original" ] && [ ! -L "$original" ] || exit 0
  [ -f "$destino" ] && [ ! -L "$destino" ] || morrer "$destino não existe" 3
  tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
  cat "$original" > "$tmp"
  [ "$(head -c 4 "$tmp")" = "OggS" ] || morrer "o som de fábrica guardado não confere"
  install -m 644 -o root -g root "$tmp" "$destino" || morrer "não consegui escrever $destino"
  rm -f "$original" "$SONS_ORIGINAIS/$evento.sha256"
  anotar "som-padrao $evento"
  ;;

atualizar)
  export DEBIAN_FRONTEND=noninteractive
  anotar "atualizar"
  apt update || exit 2
  apt full-upgrade -y -o Dpkg::Options::=--force-confold || exit 2
  ;;

pacotes)
  PERMITIDOS=" librsvg2-bin imagemagick zstd libgtk-3-bin python3 git btop bat papirus-icon-theme python3-numpy curl xz-utils unzip ffmpeg pop-fonts build-essential pkgconf libxkbcommon-dev libwayland-dev libdbus-1-dev libudev-dev just cmake patch dpkg-dev libegl1-mesa-dev libfontconfig-dev libgbm-dev libinput-dev libpixman-1-dev libseat-dev libsystemd-dev libxcb1-dev libdisplay-info-dev libglib2.0-dev libclang-dev clang libpipewire-0.3-dev libegl-dev software-properties-common "
  pedidos=()
  while IFS= read -r nome || [ -n "${nome:-}" ]; do
    [ -n "$nome" ] || continue
    case "$PERMITIDOS" in
      *" $nome "*) pedidos+=("$nome") ;;
      *) morrer "pacote fora da lista desta ponte: $nome" ;;
    esac
  done
  [ "${#pedidos[@]}" -gt 0 ] || morrer "stdin vazio"
  export DEBIAN_FRONTEND=noninteractive
  anotar "pacotes ${pedidos[*]}"
  apt-get install -y --no-install-recommends "${pedidos[@]}" || exit 2
  ;;

fastfetch)
  export DEBIAN_FRONTEND=noninteractive
  anotar "fastfetch"
  add-apt-repository -y ppa:zhangsongcui3371/fastfetch >&2 || exit 2
  apt-get install -y --no-install-recommends fastfetch >&2 || exit 2
  ;;

cosmic-comp-de-fabrica)
  [ "$(dpkg-query -W -f='${db:Status-Status}' cosmic-comp 2>/dev/null)" = installed ] || morrer "o cosmic-comp não está instalado" 3
  soma="$(awk '$2 == "usr/bin/cosmic-comp" { print $1 }' "$DPKG_INFO/cosmic-comp.md5sums" 2>/dev/null || true)"
  [ "${#soma}" = 32 ] || morrer "o dpkg não tem a soma de $COSMIC_COMP" 4
  [ "$(md5sum < "$COSMIC_COMP" 2>/dev/null | cut -d' ' -f1)" = "$soma" ] && exit 0
  export DEBIAN_FRONTEND=noninteractive
  anotar "cosmic-comp-de-fabrica"
  apt-get install -y --reinstall cosmic-comp >&2 || exit 2
  [ "$(md5sum < "$COSMIC_COMP" | cut -d' ' -f1)" = "$soma" ] || morrer "o $COSMIC_COMP ainda não bate com o pacote depois de reinstalar"
  printf 'reinstalado\n'
  ;;

gpu-compositor)
  alvo="$(gpu_detectar)"
  tmp="$(mktemp)"; tmp_o="$(mktemp)"; novo=""; trap 'rm -f "$tmp" "$tmp_o" ${novo:+"$novo"}' EXIT
  rc=0
  if [ -n "$alvo" ]; then gpu_com_linha "$alvo" > "$tmp" || rc=$?; else gpu_sem_linha > "$tmp" || rc=$?; fi
  [ "$rc" != 1 ] || exit 0
  if [ "$rc" = 2 ]; then rm -f "$ENV_ORIGINAL"; exit 0; fi
  [ "$rc" = 0 ] || morrer "não consegui montar o novo $ENV_SISTEMA"
  [ ! -L "$ENV_SISTEMA" ] || morrer "link simbólico no destino: $ENV_SISTEMA"
  [ ! -L "$ENV_ORIGINAL" ] || morrer "link simbólico no destino: $ENV_ORIGINAL"
  if [ -n "$alvo" ] && [ ! -e "$ENV_ORIGINAL" ]; then
    { cat "$ENV_SISTEMA" 2>/dev/null || true; } > "$tmp_o"
    install -d -m 755 -o root -g root "${ENV_ORIGINAL%/*}" || morrer "não consegui criar ${ENV_ORIGINAL%/*}"
    install -m 644 -o root -g root "$tmp_o" "$ENV_ORIGINAL" || morrer "não consegui guardar o $ENV_SISTEMA de antes"
  fi
  novo="$(mktemp "$ENV_SISTEMA.meow.XXXXXX")" || morrer "não consegui escrever $ENV_SISTEMA"
  install -m 644 -o root -g root "$tmp" "$novo" || morrer "não consegui escrever $ENV_SISTEMA"
  mv -f "$novo" "$ENV_SISTEMA" || morrer "não consegui escrever $ENV_SISTEMA"
  [ -n "$alvo" ] || rm -f "$ENV_ORIGINAL"
  anotar "gpu-compositor ${alvo:-tirar}"
  printf 'mudou\n'
  ;;

gpu-compositor-tirar)
  tmp="$(mktemp)"; novo=""; trap 'rm -f "$tmp" ${novo:+"$novo"}' EXIT
  rc=0
  gpu_sem_linha > "$tmp" || rc=$?
  [ "$rc" != 1 ] || exit 0
  if [ "$rc" = 2 ]; then rm -f "$ENV_ORIGINAL"; exit 0; fi
  [ "$rc" = 0 ] || morrer "não consegui montar o novo $ENV_SISTEMA"
  [ ! -L "$ENV_SISTEMA" ] || morrer "link simbólico no destino: $ENV_SISTEMA"
  novo="$(mktemp "$ENV_SISTEMA.meow.XXXXXX")" || morrer "não consegui escrever $ENV_SISTEMA"
  install -m 644 -o root -g root "$tmp" "$novo" || morrer "não consegui escrever $ENV_SISTEMA"
  mv -f "$novo" "$ENV_SISTEMA" || morrer "não consegui escrever $ENV_SISTEMA"
  rm -f "$ENV_ORIGINAL"
  anotar "gpu-compositor-tirar"
  printf 'mudou\n'
  ;;

chrome-policy)
  [ "$(dpkg-query -W -f='${db:Status-Status}' "$CHROME_PACOTE" 2>/dev/null)" = installed ] || exit 0
  tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
  printf '%s\n' "$CHROME_POLICY_TEXTO" > "$tmp"
  [ ! -L "$CHROME_POLICY" ] || morrer "link simbólico no destino: $CHROME_POLICY"
  if cmp -s "$tmp" "$CHROME_POLICY"; then exit 0; fi
  install -d -m 755 -o root -g root "$CHROME_POLICY_DIR" || morrer "não consegui criar $CHROME_POLICY_DIR"
  install -m 644 -o root -g root "$tmp" "$CHROME_POLICY" || morrer "não consegui escrever $CHROME_POLICY"
  anotar "chrome-policy"
  printf 'mudou\n'
  ;;

chrome-policy-tirar)
  [ -e "$CHROME_POLICY" ] || [ -L "$CHROME_POLICY" ] || exit 0
  rm -f "$CHROME_POLICY" || morrer "não consegui tirar $CHROME_POLICY"
  anotar "chrome-policy-tirar"
  printf 'mudou\n'
  ;;

energia-aplicar)
  [ -f "$ENERGIA" ] && [ ! -L "$ENERGIA" ] && [ -x "$ENERGIA" ] || morrer "a energia não está instalada: o «Instalar tudo» a põe" 3
  anotar "energia-aplicar"
  exec env -i PATH="$PATH" "$ENERGIA" aplicar
  ;;

ventoinha-provar)
  energia_pronta
  canal=""; resto=""
  IFS= read -r canal || [ -n "$canal" ] || morrer "stdin vazio"
  case "$canal" in pwm[1-9]) ;; *) morrer "canal fora da lista desta ponte (pwm1 a pwm9)" ;; esac
  if IFS= read -r resto || [ -n "$resto" ]; then morrer "um canal por vez"; fi
  anotar "ventoinha-provar $canal"
  exec env -i PATH="$PATH" "$ENERGIA" ventoinha-provar "$canal"
  ;;

ventoinha-gravar)
  energia_pronta
  pares=()
  while IFS= read -r par || [ -n "${par:-}" ]; do
    [ -n "$par" ] || continue
    case "$par" in
      pwm[1-9]=ventoinha|pwm[1-9]=bomba|pwm[1-9]=nada|pwm[1-9]=baixou|pwm[1-9]=subiu) ;;
      *) morrer "rótulo fora da lista desta ponte (pwmN=ventoinha|bomba|nada|baixou|subiu)" ;;
    esac
    case " ${pares[*]:-}" in *" ${par%%=*}="*) morrer "canal repetido" ;; esac
    pares+=("$par")
  done
  [ "${#pares[@]}" -gt 0 ] || morrer "stdin vazio"
  anotar "ventoinha-gravar ${pares[*]}"
  exec env -i PATH="$PATH" "$ENERGIA" ventoinha-gravar "${pares[@]}"
  ;;

ventoinha-esquecer)
  energia_pronta
  anotar "ventoinha-esquecer"
  exec env -i PATH="$PATH" "$ENERGIA" ventoinha-esquecer
  ;;

ventoinha-ensaiar)
  energia_pronta
  curva=""; pontos=""; resto=""
  IFS=' ' read -r curva pontos resto || [ -n "$curva" ] || morrer "stdin vazio"
  case "$curva" in forte|moderada|silenciosa) ;; *) morrer "curva fora da lista desta ponte (forte, moderada, silenciosa)" ;; esac
  [[ "$pontos" =~ ^[0-9]{1,3}(,[0-9]{1,3}:[0-9]{1,3}){2,6}$ ]] && [ -z "$resto" ] || morrer "pontos fora da forma desta ponte (piso,temperatura:giro,…)"
  anotar "ventoinha-ensaiar $curva $pontos"
  exec env -i PATH="$PATH" "$ENERGIA" ventoinha-ensaiar "$curva" "$pontos"
  ;;

acer-instalar)
  acer_da_casa || exit 0
  if acer_com_wmi "$GUID_JOGO" && acer_tem_predator; then
    acer_escrever "$ACER_JOGO" "$(acer_linha_do_jogo)" || true
  fi
  if acer_com_wmi "$GUID_BATERIA" && acer_sem_limite_do_kernel; then
    acer_bateria
  fi
  anotar "acer-instalar"
  ;;

limpar)
  export DEBIAN_FRONTEND=noninteractive
  anotar "limpar"
  apt autoclean -y || true
  apt autoremove -y -o Dpkg::Options::=--force-confold || true
  apt clean || true
  ;;

estado)
  printf 'ponte=%s\n' "$([ -x "$PONTE" ] && echo sim || echo nao)"
  printf 'regra=%s\n' "$([ -f "$REGRA" ] && echo sim || echo nao)"
  printf 'regra_md5=%s\n' "$(md5sum < "$REGRA" 2>/dev/null | cut -d' ' -f1)"
  printf 'regra_sha256=%s\n' "$({ sha256sum < "$REGRA"; } 2>/dev/null | cut -d' ' -f1)"
  printf 'polkit_sha256=%s\n' "$({ sha256sum < "$POLKIT"; } 2>/dev/null | cut -d' ' -f1)"
  printf 'perfil=%s\n' "$([ -r "$PERFIL" ] && echo sim || echo nao)"
  printf 'raiz=%s\n'  "$(sed -n 's/^raiz=//p' "$PERFIL" 2>/dev/null || printf '(nenhuma)')"
  printf 'hook=%s\n'  "$([ -f "$HOOK" ] && [ -x "$WRAPPER" ] && echo sim || echo nao)"
  printf 'versao=%s\n' "$(md5sum < "$PONTE" 2>/dev/null | cut -d' ' -f1)"
  ;;

regra-sudo)
  quem="${SUDO_USER:-${USER:-}}"
  case "$quem" in
    ''|root)            morrer "não sei para quem escrever a regra" ;;
    *[!a-z0-9._-]*)     morrer "nome de usuário inesperado" ;;
  esac
  cat <<REGRA_FIM
# /etc/sudoers.d/49-meowsystem-ponte — gerado por
# $PONTE regra-sudo
#
# O braço root do MeowSystem (decisão dela, 08/09/2026: "usar sudo só na
# instalação e criar um perfil naquele conf.d"). NÃO editar à mão: o install
# regrava, e \`PONTE_ROOT="nao"\` no meow.conf apaga.
#
# A regra é estreita de propósito: caminho absoluto, verbos nomeados um a um, e
# NENHUM curinga — porque nenhum verbo da ponte aceita argumento. O nome do
# arquivo e o conteúdo entram pelo STDIN, exatamente como na ponte do Hefesto ao
# lado, para que não sobre argumento livre a casar aqui.
Cmnd_Alias MEOWSYSTEM_PONTE = \\
    $PONTE desktop, \\
    $PONTE desktop-banco, \\
    $PONTE greeter-ver, \\
    $PONTE greeter-aplicar, \\
    $PONTE apt-hook-instalar, \\
    $PONTE apt-hook-remover, \\
    $PONTE completion-instalar, \\
    $PONTE completion-remover, \\
    $PONTE flatpak-global-limpar, \\
    $PONTE libreoffice-remover, \\
    $PONTE libreoffice-devolver, \\
    $PONTE som, \\
    $PONTE som-padrao, \\
    $PONTE atualizar, \\
    $PONTE pacotes, \\
    $PONTE fastfetch, \\
    $PONTE limpar, \\
    $PONTE cosmic-comp-de-fabrica, \\
    $PONTE gpu-compositor, \\
    $PONTE gpu-compositor-tirar, \\
    $PONTE chrome-policy, \\
    $PONTE chrome-policy-tirar, \\
    $PONTE energia-aplicar, \\
    $PONTE ventoinha-provar, \\
    $PONTE ventoinha-gravar, \\
    $PONTE ventoinha-esquecer, \\
    $PONTE ventoinha-ensaiar, \\
    $PONTE acer-instalar, \\
    $PONTE estado

$quem ALL=(root) NOPASSWD: MEOWSYSTEM_PONTE
REGRA_FIM
  ;;

''|-h|--help|ajuda)
  sed -n '2,60p' "$0"
  printf '\nverbos: desktop · desktop-banco · greeter-ver · greeter-aplicar ·\n'
  printf '        apt-hook-instalar · apt-hook-remover · completion-instalar ·\n'
  printf '        completion-remover · flatpak-global-limpar · libreoffice-remover ·\n'
  printf '        libreoffice-devolver · som · som-padrao · atualizar · pacotes ·\n'
  printf '        fastfetch ·\n'
  printf '        limpar · cosmic-comp-de-fabrica · gpu-compositor ·\n'
  printf '        gpu-compositor-tirar · chrome-policy · chrome-policy-tirar ·\n'
  printf '        energia-aplicar · acer-instalar ·\n'
  printf '        ventoinha-provar · ventoinha-gravar · ventoinha-esquecer ·\n'
  printf '        ventoinha-ensaiar ·\n'
  printf '        estado ·\n'
  printf '        regra-sudo\n'
  ;;

*) morrer "verbo desconhecido: $verbo" ;;
esac
exit 0
