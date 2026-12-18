#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
T="$(mktemp -d)"; trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$T"' EXIT
falhas=0
ok()    { printf '  ok    %s\n' "$1"; }
falha() { printf '  FALHA %s\n' "$1"; falhas=$((falhas + 1)); }
igual() { if [ "$2" = "$3" ]; then ok "$1"; else falha "$1 (esperado '$3', veio '$2')"; fi; }

export HOME="$T/lar"
BINDIR="$HOME/.local/bin"; mkdir -p "$BINDIR" "$T/novo"
BINARIO="$BINDIR/meowsystem-teste"
MEOW_ESTADO="$T/estado"
_nome() { echo teste; }
meow_muda() { echo "muda: $*" >> "$T/avisos"; }
meow_manifesto_registrar() { :; }
eval "$(sed -n '/^_sha() /p; /^_applet_velho_encerrar() {/,/^}/p; /^_instalar_binario() {/,/^}/p' "$RAIZ/scripts/extensoes_build.sh")"

# O processo de mentira é uma cópia do bash parada num read: o sleep do coreutils em Rust (Ubuntu 26.04) é um
# binário de vários nomes e sai na hora quando roda com outro nome.
SLEEP="$(command -v bash)"; TRUE="$(command -v cat)"
cp "$SLEEP" "$T/novo/sleep"; cp "$TRUE" "$T/novo/true"
mkfifo "$T/fila"
sobe() { cp "$1" "$2"; "$2" -c 'read -t 600 _ <> "$0"' "$T/fila" >/dev/null 2>&1 & PID=$!; }
vivo() { kill -0 "$1" 2>/dev/null && echo vivo || echo morto; }
espera() { local i; for i in 1 2 3 4 5 6 7 8 9 10; do [ "$(vivo "$1")" = morto ] && return 0; sleep 0.1; done; }

printf '\n1. o applet que a barra já subiu e o binário que mudou\n'
mkdir -p "$T/painel"
sobe "$SLEEP" "$T/painel/painel-falso"; P_PAINEL=$PID
sobe "$SLEEP" "$BINDIR/meowsystem-outro"; P_OUTRO=$PID
sobe "$SLEEP" "$BINARIO"; P_VELHO=$PID
sleep 0.2
_instalar_binario "$T/novo/true"; rc=$?
espera "$P_VELHO"
igual "instalar o binário novo sai 0" "$rc" 0
igual "o processo que rodava o binário apagado do applet foi encerrado" "$(vivo "$P_VELHO")" morto
igual "o applet que não mudou segue vivo" "$(vivo "$P_OUTRO")" vivo
igual "o painel nunca é tocado" "$(vivo "$P_PAINEL")" vivo
igual "o aviso diz o pid" "$(grep -c "pid $P_VELHO" "$T/avisos")" 1
kill "$P_OUTRO" "$P_PAINEL" 2>/dev/null

printf '\n2. o binário reposto igual não mata quem já roda o mesmo código\n'
rm -f "$T/avisos"
sobe "$SLEEP" "$BINARIO"; P_IGUAL=$PID
sleep 0.2
_instalar_binario "$T/novo/sleep"
sleep 0.3
igual "o mesmo conteúdo: o processo segue vivo e nada é avisado" "$(vivo "$P_IGUAL") [$(cat "$T/avisos" 2>/dev/null)]" "vivo []"
kill "$P_IGUAL" 2>/dev/null

printf '\n3. sem processo velho, nada a encerrar\n'
rm -f "$T/avisos"
_instalar_binario "$T/novo/true"; rc=$?
igual "sai 0 e não avisa nada" "$rc [$(cat "$T/avisos" 2>/dev/null)]" "0 []"

[ "$falhas" = 0 ] && { echo "extensoes-applet-velho.sh: tudo verde"; exit 0; }
echo "extensoes-applet-velho.sh: $falhas falha(s)"; exit 1
