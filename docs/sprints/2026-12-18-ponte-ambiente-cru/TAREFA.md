# A ponte de app_id não depende do ambiente de quem chama

## Medido (18/12/2026, Meow-portatil e nitro-5)

- `meow-atualiza.service` (ambiente da sessão) terminou com «pontes de app_id já conformes».
- Minutos depois, `meow doctor` por ssh pediu a remoção das duas pontes do Boxy SVG, e o
  `meow doctor --consertar` removeu: a janela do Boxy SVG ficou sem casar na dock.
- No mesmo disco: `XDG_DATA_DIRS` vazio dá «o alvo com.boxy_svg.BoxySVG.desktop não está instalado»; com o
  valor da sessão dá «2 a criar».

## Causa

`scripts/appid_sonda.py:caminhos_xdg` monta o parque só com `XDG_DATA_HOME` e `XDG_DATA_DIRS`. Quem põe as
exportações do flatpak no `XDG_DATA_DIRS` é o perfil da sessão; ssh, cron e unidade sem o ambiente importado não
têm. O alvo some, a ponte vira órfã e o doctor apaga ponte boa.

## Cura na origem

`caminhos_xdg` sempre inclui as exportações do flatpak do home e do sistema, na ordem da sessão (home, flatpak
do home, flatpak do sistema, `XDG_DATA_DIRS`), como o `ocultar_casa.sh` já faz. A pasta do sistema obedece a
`MEOW_APLICATIVOS_FLATPAK`, a mesma chave que os testes já usam.

## Prova

`tests/janela-sem-app-id.sh`, seção «o ambiente sem flatpak no XDG_DATA_DIRS»: com o alvo só na exportação do
flatpak e o `XDG_DATA_DIRS` sem ela, `--aplicar` cria a ponte e `--conferir` não pede remoção. Falha antes da
cura. Depois: `tests/todos.sh --portatil` verde e as três pontes conformes por ssh nos dois notebooks.
