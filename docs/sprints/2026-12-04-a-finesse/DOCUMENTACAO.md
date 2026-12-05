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
