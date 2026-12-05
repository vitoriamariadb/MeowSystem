# A documentação sem repetição (04/12/2026)

Pedido dela, 22h05: «Não podemos ter infos repetidas em arquivos diferentes. Simplificamos tudo resumimos tudo.
Excluimos todo desnecessário». Soma-se aos quatro cortes aprovados às 21h40.

## O que se mediu
29 arquivos de texto fora de `docs/sprints`, 536 KB. Frase literal repetida entre arquivos quase não há: a repetição
é do mesmo fato recontado. Os maiores: `docs/PACKS.md` 139 KB, `meow.conf.exemplo` 127 KB (93% comentário), as duas
`PROCEDENCIA.md` 45 KB cada, `docs/DECISOES.md` 25 KB, `dados/patches/LEIA-ME.txt` 22 KB, `docs/COSMIC-THEMING.md` 22 KB.

## A cura: cada fato num arquivo só
| fato | mora em | sai de |
|---|---|---|
| o que é, instalar, comandos | `README.md` | `docs/ESTADO-FINAL.md` (1 e 5) |
| quem escreve o quê, onde mora o que é de quem usa | `docs/FRONTEIRA.md` | `docs/ESTADO-FINAL.md` (2 e 3), `scripts/app/LEIA-ME.md` |
| o que acontece sozinho, o build, o disco, a volta | `docs/MANUTENCAO.md` | `docs/ESTADO-FINAL.md` (4), `dados/patches/LEIA-ME.txt` |
| como fazer um pack | `docs/PACKS.md`, curto | a história e os exemplos longos |
| o que se mediu do COSMIC | `docs/COSMIC-THEMING.md`, só a regra | a narrativa de como se chegou nela |
| crédito e licença de arte | o `CREDITOS.md` e a `PROCEDENCIA.md` de cada pack | `docs/CREDITOS.md`, `docs/SONS.md` |
| decisão de quem usa | `docs/DECISOES.md` | qualquer outro que a reconte |
| chave do `meow.conf` | `meow.conf.exemplo`: `# @`, `# >`, opções | a história em comentário |
| patch do compositor | o commit e a linha da `series` | cabeçalho longo do `.patch`, `LEIA-ME.txt` |

## Como se prova
Cada corte com os testes que citam o arquivo verdes (`tests/decisoes.sh`, `caminhos-do-manual.sh`, `readme.sh`,
`numeros.sh`, `frases-velhas.sh`, `nada-manda-digitar.sh` e os 49 que leem o `meow.conf.exemplo`), a suíte portátil
inteira no fim, e a conta de KB de antes e de depois.

## Estado (04/12, 22h20)

| corte | antes | depois | estado |
|---|---|---|---|
| `docs/ESTADO-FINAL.md` fundido na FRONTEIRA e na MANUTENCAO; a lista das portas só no README | 7 KB | 0 | feito |
| `dados/patches/`: `LEIA-ME.txt`, sete cabeçalhos de `.patch` e o cabeçalho da `series` | 22 KB + 573 linhas | 1 KB + 71 linhas | feito, com o corpo de cada patch byte a byte igual |
| `meow.conf.exemplo` | 127 KB | 23 KB | feito: o catálogo que o painel deriva é idêntico nas 132 chaves, campo a campo |
| `docs/COSMIC-THEMING.md` | 22 KB | 5 KB | feito, com os números de seção que o código cita |
| `docs/sprints` de 23 a 25/11 | 56 arquivos | 0 | feito, com a cópia em `~/Backups/meowsystem/sprints-de-23-a-25-11/` |
| `docs/PACKS.md` | 139 KB | | por fazer: é o contrato do formato; `tests/pack.sh` valida os exemplos JSON dele e o `scripts/pack.py` cita seis seções pelo nome («As 26 cores», «Se o seu tema não tem um claro», «Fonte e derivados», «O logo do pack», «A base de ícones», «O que um pack não pode fazer») |
| `docs/CREDITOS.md`, `docs/SONS.md`, o `CREDITOS.md` e o `wallpapers/CREDITOS.md` de cada pack | 36 KB | | por fazer: o crédito de arte fica no pack, o `docs/CREDITOS.md` vira o índice e o que não é de pack; sai a história («até 21/09…») |
| `packs/meowsystem/mascote/LEIA-ME.md`, `scripts/temas-de-apps/spotify/RECUPERACAO.md`, `packs/*/LEIA-ME.md`, `tests/oraculo/LEIA.md`, `scripts/app/GLOSSARIO.md` | 30 KB | | por fazer: ler e cortar; o GLOSSARIO é dado do `tests/glossario.sh` |
| as `PROCEDENCIA.md` | 2 × 45 KB | | ficam: são o registro de licença, e o `.ignore` já as tira da leitura padrão |

Achado para outro bloco: o painel decide de onde vêm as opções de uma chave por palavra solta no comentário do
`meow.conf.exemplo` (`ponteiro`, `ícone`, `packs/<id>/mascote/`, em `FONTES_DO_DISCO` do `servidor.py`). Por isso
quatro chaves seguem com uma linha de ajuda que não é opção nem etiqueta. A cura é uma etiqueta declarada, como
`[essencial]`.
