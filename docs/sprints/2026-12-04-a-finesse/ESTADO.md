# A finesse (04/12/2026)

Quem coordena faz sozinho, sem agente (pedido dela). Os commits saem com a coautoria do André e a assinatura SSH
dela; no fim, `master`.
No nitro-5 fica só o Dracula.

## Onde está (04/12, 22h25)

No `master` (`e2099c4`, CI rodando): os seis applets com gato no meowsystem e o desenho de antes como próprio do
Dracula; o ZapZap com a bandeja que segue o flavor claro; as pastas de sprint de 23 a 25/11 fora do tronco; o patch
do movimento antes do dos nomes na série (o CI do `62da161` e do `6a4d7fd` caiu por isso, em
`tests/nomes-nas-duas-telas.sh`; a suíte portátil local passou 153 de 153 no `e2099c4`).

No ramo `bloco/docs` (`.worktrees/docs-0412`, quatro commits sobre o `e2099c4`, suíte portátil rodando): os cortes de
documentação do pedido dela das 22h05. O estado e o que falta estão em `DOCUMENTACAO.md`.

### Próximo passo, na ordem
1. CI do `e2099c4` verde: `meow atualizar` no portátil, no `meowsystem` e no `nitro-5`; depois do avanço, repor
   `AGENTS.md` e `GSD.md` de `~/.cache/meow-leva/finesse-0412/locais/` em cada clone (o git os apaga; agora são
   ignorados) e rodar `meow doctor`.
2. Suíte portátil do `bloco/docs` verde: `git push origin bloco/docs:master`, esperar o CI, `meow atualizar` de novo.
3. O `atualizar` do zsh nos três (ela disse «Sim, nos três hoje»): `~/.cache/meow-leva/finesse-0412/atualizar-sem-tty.sh`
   em cada PC (no portátil o sudo sem terminal já passa; nos outros dois o roteiro põe um `sudo -A` na frente do PATH
   só para aquela execução). O registro fica em `~/.cache/meow-leva/atualizar-0412/atualizar.log`. O compositor novo
   vale no próximo login de cada PC.
4. Fechar o item `d4ed6ca2` da fila (`irmaos fila feito d4ed6ca2`).
5. Bloco seguinte: `DOCUMENTACAO.md` (PACKS, créditos, os LEIA-ME), `PAPEIS.md` (a Filigrana tem rascunho em
   `~/.cache/meow-leva/finesse-0412/papeis/`), os dois defeitos do papel de parede e `PENDENCIAS.md`.

Feito fora do git:
- `~/.config/meow/assinantes` dos três PCs igual à semente (duas linhas: nitro-5 e a dela).
- zsh: `567b8d0` no Andromeda-OS (a Aurora aceita a folga do `OS`; o `park` aceita os dois nomes). Nada a portar.
- FogStripper à mão copiado do desktop para o portátil.

Achados sem cura ainda:
- O palco com a casa real copiada (`PALCO_ORIGEM` padrão) não desenha nada na foto; com a origem vazia desenha.
- A rede cabeada do portátil caiu às 20h55: o NetworkManager acusou conflito de IP da `enp64s0` com o Wi-Fi do
  próprio notebook. Voltou pela conexão `Beholder`; a cabeada ficou como estava.
- O `atualizar` do zsh chama `sudo` sem `-A`: por ssh, sem terminal, ele não acha o askpass.

## O pedido, em lista fechada
1. Install completo nos três PCs, log lido, erros e cura proposta numa página.
2. Os dois PCs dela com o tema dos gatos certo; toda arte dentro de `packs/`; o que falta num PC se arruma lá.
3. O Desempenho sem gato no `meowsystem` (barra e menu), no estilo do conta-gotas, da prancheta e do novelo.
4. Página de decisões (aprovado, reprovado, texto) com os mockups.
5. Animações mais suaves, no painel do app e no COSMIC.
6. O atualizar nos três PCs: o que quebra e como o MeowSystem fica mais esperto e idempotente.
7. Ler os commits de 23 a 25/11, o que voltou, os papéis de parede (bug e arte final dos dois packs), o zsh nos três,
   as sprints legadas e a documentação (conflito e peso).

## As duas páginas
- Relatório do install: https://claude.ai/artifact/T44gWcgPwckrX5PtQYLBtU (nove achados, cada um com a cura).
- Decisões: https://claude.ai/artifact/2HFmMwaSYXGx6QwXtuQfc3 (27 fichas). As respostas dela ficam na coleção `decisoes`
  do banco da página (campos `estado`, `escolha`, `texto`, `quando`; o id do documento é o da ficha). Ler de lá antes de
  escrever código.
- Fontes das páginas, mockups em SVG e roteiros de medida: `~/.cache/meow-leva/finesse-0412/` (portátil).

## Medido
- Install de 04/12, `rc=0` nos três, 2 passagens cada (`~/.cache/meow-leva/install-2026-12-04.log` em cada PC).
  Portátil mexeu `forma` e `janelas`; desktop `jogos` e `dock`; nitro-5 `completar_icones`.
- Doctor logo depois: portátil e nitro-5 saem 1 pela linha `disco`; desktop sai 0.
- O `origin/master` tem dois commits do André pela web (`4a0c276`, `73244f1`: apagam `AGENTS.md` e `GSD.md`), sem
  assinatura da casa e com o run `testes` vermelho: o `meow atualizar` dos três espera, e `tests/decisoes.sh`,
  `tests/arvore.sh` e `tests/caminhos-do-manual.sh` leem os dois arquivos. O `8536430` é verde e assinado, e o portátil
  e o nitro-5 não chegam nele porque o `_at_verde_mais_novo` para no topo sem assinatura.
- Desktop no COSMIC 1.12 com compositor, menu, portal e dock em «ok» (9 patches). Portátil (148 pacotes) e nitro-5 (84)
  no 1.11.
- Tema dos gatos: os ícones da barra são os mesmos arquivos nos dois PCs dela. Sem gato no pack: `performance*.svg`
  (sete), `now-playing`, `quick-settings`, `status-hub`, `drives`, `ascii-battery`, `leitura`.
- Arte fora de `packs/`: nenhuma versionada. No estado de quem usa, os desenhos à mão diferem: portátil tem Câmera,
  Cherry Studio e Startup Configuration; desktop tem FogStripper e o Godot destravado.
- Papéis desenhados: 6 no `meowsystem`, 19 no `dracula`. Com arte por terminar: `patinhas`, `telhados`, `janela`;
  `corvo`, `camposanto` (avulso), `nave`, `portao`, `filigrana`. O carrossel está ativo (49 imagens) nos dois PCs dela.
- `meow pack sincronizar meowsystem` sai 1 (duas linhas mortas no `procedencia.tsv`, achado de 25/11).
- Animação: o painel tem transição em `estilo.css` (18 linhas) e `manter.css` (2). No COSMIC as durações são constantes
  do compositor (`ANIMATION_DURATION` 350 ms, `MINIMIZE_ANIMATION_DURATION` 560 ms, em `src/shell/`).
- zsh: portátil e desktop limpos em `8ad5821`; nitro-5 com 17 arquivos sem commit há mais de 72 h (do André, não
  tocado). Fila da casa: 31 abertos.
- `meowsystem.local` falhou em 4 de cerca de 10 conexões por ssh (mDNS); o IP é 192.168.1.20.
