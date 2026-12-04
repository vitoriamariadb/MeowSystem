#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
falhas=0
ok()    { printf '  ok    %s\n' "$*"; }
falha() { printf '  FALHA %s\n' "$*"; falhas=$((falhas+1)); }
command -v python3 >/dev/null 2>&1 || { printf 'pulado: sem python3\n'; exit 3; }
MIGRAR="$RAIZ/scripts/migrar_conf.py"
ultima="$(grep -oE '^[A-Z][A-Z_0-9]*=' "$RAIZ/meow.conf.exemplo" | tail -1 | tr -d '=')"

echo "== o conf com CRLF segue com CRLF depois de ganhar a chave que faltava"
grep -v "^$ultima=" "$RAIZ/meow.conf.exemplo" | sed 's/$/\r/' > "$T/conf-crlf"
python3 "$MIGRAR" "$T/conf-crlf" "$RAIZ/meow.conf.exemplo" > "$T/saida" 2>&1; rc=$?
[ "$rc" = 0 ] && grep -q "^$ultima=" "$T/conf-crlf" && ok "a chave $ultima entrou" || falha "a chave não entrou (rc=$rc): $(cat "$T/saida")"
sem_cr="$(grep -cv $'\r$' "$T/conf-crlf")"
[ "$sem_cr" = 0 ] && ok "toda linha termina em CRLF" || falha "$sem_cr linha(s) perderam o CRLF"
grep -q $'\r\r$' "$T/conf-crlf" && falha "há linha com CR dobrado" || ok "sem CR dobrado"
antes="$(sha256sum < "$T/conf-crlf")"
python3 "$MIGRAR" "$T/conf-crlf" "$RAIZ/meow.conf.exemplo" > /dev/null 2>&1
[ "$(sha256sum < "$T/conf-crlf")" = "$antes" ] && ok "a segunda passada não reescreve" || falha "a segunda passada mexeu no arquivo"

echo "== o conf com LF segue com LF"
grep -v "^$ultima=" "$RAIZ/meow.conf.exemplo" > "$T/conf-lf"
python3 "$MIGRAR" "$T/conf-lf" "$RAIZ/meow.conf.exemplo" > /dev/null 2>&1
grep -q $'\r' "$T/conf-lf" && falha "apareceu CR num conf que não tinha" || ok "nenhum CR entrou"

echo "== o install guarda o conf de antes quando vai migrar, e só quando vai"
H="$T/casa"; mkdir -p "$H/.config/meow"
grep -v "^$ultima=" "$RAIZ/meow.conf.exemplo" > "$H/.config/meow/meow.conf"
velho="$(sha256sum < "$H/.config/meow/meow.conf")"
instalar() {
  env -i PATH="$PATH" HOME="$H" USER=t NO_COLOR=1 MEOW_IGNORA_DESKTOP=1 MEOW_PONTE=/nao/existe MEOW_BACKUPS="$1" \
    bash "$RAIZ/install.sh" --etapa conf 2>&1
}
saida="$(instalar "$T/guarda1")"
copia="$T/guarda1/antes$H/.config/meow/meow.conf"
[ -f "$copia" ] && [ "$(sha256sum < "$copia")" = "$velho" ] && ok "a cópia de antes é o conf como estava" || falha "sem cópia de antes do conf: $(tail -3 <<< "$saida")"
grep -q "^$ultima=" "$H/.config/meow/meow.conf" && ok "e o conf ganhou a chave" || falha "o conf não foi migrado"
saida="$(instalar "$T/guarda2")"
[ ! -e "$T/guarda2/antes$H/.config/meow/meow.conf" ] && ok "sem migração pendente, não guarda nada" || falha "guardou cópia sem ter o que migrar"

[ "$falhas" = 0 ] && { echo "ok: o conf migrado guarda o de antes e mantém o fim de linha"; exit 0; }
echo "FALHOU: $falhas achado(s)"; exit 1
