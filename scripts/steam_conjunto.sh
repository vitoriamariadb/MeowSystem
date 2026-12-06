#!/usr/bin/env bash
set -uo pipefail

STEAM="$HOME/.steam/steam"
LIBVDF="$STEAM/steamapps/libraryfolders.vdf"
ESTADO="${MEOW_ESTADO:-$HOME/.local/state/meowsystem}"
GUARDADO="$ESTADO/steam-conjunto"

uso() {
  printf 'uso: %s mudou | rodar <comando…>\n' "$(basename "$0")" >&2
  printf '  mudou   sai 0 se os jogos instalados da Steam mudaram desde a última volta, 1 se são os mesmos\n' >&2
  printf '  rodar   roda o comando e, se ele não errou (0, 1 ou 3), guarda os jogos que viu antes dele\n' >&2
}

bibliotecas() {
  { printf '%s\n' "$STEAM"
    [ -r "$LIBVDF" ] && awk -F'"' '/^[[:space:]]*"path"/ {print $4}' "$LIBVDF"
  } | while IFS= read -r p; do
        [ -n "$p" ] || continue
        readlink -f -- "$p" 2>/dev/null || printf '%s\n' "$p"
      done | sort -u
}

conjunto() {
  local lib m manifestos=()
  while IFS= read -r lib; do
    for m in "$lib"/steamapps/appmanifest_*.acf; do
      [ -r "$m" ] && manifestos+=("$m")
    done
  done < <(bibliotecas)
  [ "${#manifestos[@]}" -gt 0 ] || return 0
  awk '
    function soltar() {
      if (id == "") return
      print id, ((int(flags / 4) % 2) ? "pronto" : "baixando")
    }
    FNR == 1 {
      soltar()
      id = FILENAME; sub(/.*appmanifest_/, "", id); sub(/\.acf$/, "", id)
      if (id !~ /^[0-9]+$/) id = ""
      flags = 4
    }
    /^[[:space:]]*"StateFlags"/ { split($0, c, "\""); flags = c[4] + 0 }
    END { soltar() }
  ' "${manifestos[@]}" 2>/dev/null | sort -u
}

guardar() {
  local tmp
  mkdir -p "$ESTADO" 2>/dev/null || return 1
  tmp="$(mktemp "$ESTADO/.steam-conjunto.XXXXXX")" || return 1
  if ! { printf '%s\n' "$1" > "$tmp" && mv -f "$tmp" "$GUARDADO"; }; then
    rm -f "$tmp"
    return 1
  fi
}

case "${1:-}" in
  mudou)
    [ -f "$GUARDADO" ] || exit 0
    [ "$(conjunto)" = "$(cat "$GUARDADO" 2>/dev/null)" ] && exit 1
    exit 0 ;;
  rodar)
    shift
    [ "$#" -gt 0 ] || { uso; exit 2; }
    visto="$(conjunto)"
    "$@"; rc=$?
    case "$rc" in 0|1|3) guardar "$visto" ;; esac
    exit "$rc" ;;
  -h|--ajuda|--help) uso; exit 0 ;;
  *) uso; exit 2 ;;
esac
