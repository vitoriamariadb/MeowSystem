# Vigia da Steam não acorda a cada manifesto regravado (06/12/2026 00h10)

## Medido
- `meow-steam.path` (escrito por `scripts/vigia_steam.sh`) vigia `PathChanged=` do `steamapps` INTEIRO. Qualquer
  manifesto que a Steam regrava acorda o `meow-steam.service`: `sleep 45` + `jogos_steam.sh`, ~1,1 s de CPU cada, em
  rodízio enquanto se joga (journal 05/12 23:53–23:57: Starting/Finished a cada ~3–40 s).
- O gatilho de hoje (o `appmanifest_1912410.acf` travado, falha a cada 6 s) foi tirado às 00h05, mas a Steam também
  regrava manifestos ao jogar, baixar e atualizar: o vigia precisa ser barato por construção.
- Relatório: `/mnt/Apate/Desenvolvimento/QOL-Mod-Minecraft-Dungeons-II/processo/achados/2026-12-05-r28-engasgo.md`.

## A cura, na origem
O vigia existe para tirar do lançador o jogo DESINSTALADO. Ele só precisa agir quando o conjunto de jogos instalados
muda (some um `appmanifest_*.acf`). Então:
1. Antes de qualquer trabalho (e antes do `sleep 45`), comparar a lista de appids instalados com a última guardada em
   `~/.local/state/meowsystem/`; igual → sair em milissegundos, sem tocar em nada.
2. Limitar a frequência do gatilho na unidade (`TriggerLimitIntervalSec`/`TriggerLimitBurst`) e rodar com prioridade
   baixa (`Nice=19`, `IOSchedulingClass=idle`, `CPUWeight` baixo).
3. A unidade instalada sai do `vigia_steam.sh`: o que ele escreve é o que muda.

## Como se prova
Teste em `tests/` (o padrão do repo): manifesto regravado com o mesmo conjunto de appids → o serviço sai sem chamar o
`jogos_steam.sh`; manifesto removido → chama. Com a comparação quebrada à mão, reprova. A unidade gerada tem o limite
e a prioridade. As réguas do repo verdes.

## Regras
Worktree própria a partir de `master`, branch `vigia-steam-barato`. Regras de commit do repo. Não reinstalar a
unidade (quem coordena reinstala). Sem sudo. Push: só quem coordena. Porte para o Spellbook (André): item na fila,
quem coordena decide.
