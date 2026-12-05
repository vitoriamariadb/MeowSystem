#!/usr/bin/env bash
set -uo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
PATCH="$RAIZ/dados/patches/cosmic-comp-movimento-suave.patch"
falhas=0
ok()    { printf '  ok    %s\n' "$*"; }
falha() { printf '  FALHA %s\n' "$*"; falhas=$((falhas+1)); }
mais() { grep -E '^\+' "$PATCH" | grep -v '^+++'; }

echo "== o patch do movimento está na série, obrigatório, com marcador próprio"
grep -qE '^req[[:space:]]+cosmic-comp-movimento-suave\.patch[[:space:]]+AURORA-MOVIMENTO-SUAVE$' "$RAIZ/dados/patches/series" \
  && ok "linha req na série" || falha "o patch não está na série como req"
[ "$(grep -cE '^(req|opt)[[:space:]]' "$RAIZ/dados/patches/series")" = "$(grep -cE '^req[[:space:]]' "$RAIZ/dados/patches/series")" ] \
  && ok "a série segue toda obrigatória" || falha "há patch opcional na série"
mais | grep -qF '"AURORA-MOVIMENTO-SUAVE-2"' && mais | grep -qE '^\+ *#\[used\]' \
  && ok "o marcador sobrevive ao linker" || falha "falta o marcador com #[used]"

echo "== a curva: pousa devagar em vez de largar devagar"
n="$(mais | grep -c 'EaseOutQuart as EaseInOutCubic')"
[ "$n" = 6 ] && ok "os seis arquivos do shell trocam a curva no import" || falha "a curva devia trocar em 6 imports, troca em $n"
grep -q '^diff --git a/src/backend/' "$PATCH" && falha "o patch toca o backend de render" || ok "o backend de render fica como veio"

echo "== as durações são do patch das áreas: este não toca em linha que outro patch muda"
grep -E '^[+-]' "$PATCH" | grep -v '^+++\|^---' | grep -q 'Duration::from_millis' \
  && falha "o patch mexe numa duração, que o cosmic-comp-sem-workspace-vazio.patch já muda" || ok "nenhuma duração neste patch"
dependentes="$(python3 -I - "$RAIZ/dados/patches" <<'PY'
import re, sys, pathlib
d = pathlib.Path(sys.argv[1])
serie = [l.split()[1] for l in (d / "series").read_text().splitlines() if l.startswith("req")]
poe, tira = {}, {}
for nome in serie:
    arq = None
    for l in (d / nome).read_text(errors="replace").splitlines():
        if l.startswith("+++ "):
            arq = l[4:].split("\t")[0]
        elif arq and l.startswith("+") and not l.startswith("+++"):
            poe.setdefault((nome, arq), set()).add(l[1:].strip())
        elif arq and l.startswith("-") and not l.startswith("---"):
            tira.setdefault((nome, arq), set()).add(l[1:].strip())
for (nome, arq), linhas in sorted(tira.items()):
    for (outro, arq2), postas in poe.items():
        if outro != nome and arq2 == arq:
            for l in sorted(linhas & postas):
                if len(l) >= 12:
                    print(f"{nome} tira de {arq} a linha que {outro} põe: {l}")
PY
)"
[ -z "$dependentes" ] && ok "nenhum patch da série tira linha que outro patch da série põe: cada um entra sozinho no fonte de fábrica" \
  || falha "patch que só entra depois de outro (o ensaio é um por um no fonte de fábrica): $dependentes"

echo "== a janela que surge: só a janela nova, pelo caminho do desminimizar"
mais | grep -q 'pub fn surgir(&mut self, mapped: &CosmicMapped)' && ok "FloatingLayout::surgir existe" || falha "falta o surgir"
[ "$(mais | grep -c 'floating_layer.surgir(&mapped);')" = 1 ] && ok "chamado num lugar só, o de janela nova" || falha "o surgir devia ser chamado uma vez"
mais | grep -q 'Animation::Unminimize' && ok "reusa a animação do desminimizar, que já escala e esmaece" || falha "o surgir não reusa o desminimizar"
grep -E '^[+-]' "$PATCH" | grep -v '^+++\|^---' | grep -q 'fn map_anchored\|fn map_internal' \
  && falha "o patch mexe no map_internal: soltar janela arrastada passaria a animar" || ok "map_internal fica como veio"
mais | grep -qiE 'zenity|chrome|firefox|steam' && falha "o patch cita um app" || ok "o código não cita app nenhum"

[ "$falhas" = 0 ] && { echo "ok: o movimento do compositor está na série"; exit 0; }
echo "movimento-do-compositor: $falhas falha(s)"; exit 1
