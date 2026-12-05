# A finesse (04/12/2026)

Quem coordena faz sozinho, sem agente (pedido dela). Os commits saem com a coautoria do André e a assinatura SSH
dela; no fim, `master`.
No nitro-5 fica só o Dracula.

## Onde está (04/12, 20h45): ler isto primeiro
Nada foi para o `master` ainda. O trabalho está no ramo `bloco/icones` (árvore `.worktrees/icones-0412`, que já contém
o `bloco/destravar`), publicado como `finesse-0412` no PR https://github.com/vitoriamariadb/MeowSystem/pull/3.

O que o ramo tem: atualização que pula o topo sem assinatura e diz o desfecho; `AGENTS.md` e `GSD.md` só nos clones
(decisões 17 e 68); a chave dela em `dados/assinantes`; `forma` e `completar_icones` dizem o que mudaram; procedência do
`meowsystem`; etapa `espaco` (78 etapas) com prova; Wi-Fi W1 e pata do Desempenho; Câmera, Startup e Cherry Studio à
mão no pack (decisão 69); movimento do painel; migração do `meow.conf` com CRLF e cópia de antes; quatro conflitos do
manual.

Feito fora do git:
- `~/.config/meow/assinantes` dos três PCs igual à semente nova (duas linhas: nitro-5 e a dela). A ponta do ramo passa
  no `verify-commit` com a lista da casa.
- zsh: `567b8d0` no Andromeda-OS (a Aurora aceita a folga do `OS`; o `park` aceita os dois nomes). Nada a portar.
- FogStripper à mão copiado do desktop para o portátil.

Em voo:
- CI do PR 3 (uns 40 min) e a suíte local na ponta do ramo: `~/.cache/meow-leva/suite-2026-12-04-icones.log`.
- `app-completo.py` é vermelho desde o `fc1f25b`: «[tema] a gravação passou do teto de 240s». A gravação roda um
  `install.sh` inteiro na casa de brinquedo, com dez testes ao lado. Medida em `~/.cache/meow-leva/finesse-0412/vigia-app-completo.log`.
- Movimento do COSMIC, nível 1 e a janela flutuante que surge: `~/.cache/meow-leva/finesse-0412/comp-dev/`
  (`antes/src`, `a/src`, `cosmic-comp-movimento-suave.patch` já aplicando limpo, `movimento-do-compositor.sh` é o teste
  de texto, `sonda-surgir.sh` grava o palco a 60 quadros). Referência medida com o compositor de hoje: a janela aparece
  inteira num quadro só. Falta medir o binário novo (`a/target/release/cosmic-comp`), e então pôr o patch na `series`.
- Achado: o palco com a casa real copiada (`PALCO_ORIGEM` padrão) não desenha nada na foto; com a origem vazia desenha.

Próximo passo, em ordem:
1. Provar o patch no palco, pôr em `dados/patches/` com a linha `req`, o teste em `tests/todos.sh`, commit, push no PR.
2. Com o CI verde: `git push origin bloco/icones:master` (ff), esperar o run `testes` do `master`.
3. `meow atualizar` nos três. Depois de cada ff, repor `AGENTS.md` e `GSD.md` de
   `~/.cache/meow-leva/finesse-0412/locais/`, que o git apaga. Conferir o doctor.
4. `atualizar` (a função do zsh: apt full-upgrade, guarda do kernel, topgrade) nos três; ler o que quebra. Os notebooks
   vão ao COSMIC 1.12 e o compositor novo vale no próximo login.
5. Bloco seguinte: papéis (retoques aprovados, três pares novos, corvo e camposanto com folha antes), os dois defeitos
   dos papéis (`semear-se-faltar` e o mesmo nome em duas pastas), o resto dos applets com gato, a janela que fecha,
   menus e dock do movimento, a lista de cortes da documentação (`PACKS.md` 136 KB, `meow.conf.exemplo` 124 KB,
   cabeçalhos dos patches, `docs/sprints` com 56 arquivos), `vizinhos.conf`.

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

## Conflitos de documentação vistos de passagem (a leitura inteira falta)
- `dados/patches/series`: «todos são `req`» (28/09) contra `docs/MANUTENCAO.md`, que descreve patch opcional; o
  cabeçalho ainda diz que quem aplica é o `aurora-cosmic-comp-ws.sh`, e um parágrafo diz que o de cima envelheceu.
- `meow --help` diz «sudo só no fim» no `meow compositor`; `docs/MANUTENCAO.md` diz build sem sudo.
- `scripts/forma.sh` diz que o patch compila em «~4 min»; `docs/MANUTENCAO.md` diz até meia hora.
- Ícones autorais: `packs/meowsystem/LEIA-ME.md` diz onze, `docs/PACKS.md` diz 44 e 11 por flavor, o `meow pack info`
  conta 36.
- `docs/PACKS.md` mostra `"formato": 1` no exemplo; os dois packs são formato 2.

## Em voo
- `./tests/todos.sh` inteiro no portátil, linha de base antes de qualquer código:
  `~/.cache/meow-leva/suite-2026-12-04-base.log`.

## Próximo passo
1. Ler as respostas dela na página de decisões.
2. Resolver o `AGENTS.md` e o `GSD.md` conforme a ficha `agents-gsd`; sem isso não há push que passe no CI.
3. Código do que ela aprovou, cada cura com teste; os SVG escolhidos entram em `packs/meowsystem/icones/sistema/`.
   sistema nos três PCs (os notebooks vão ao COSMIC 1.12; o compositor novo vale no login seguinte).
5. A leitura inteira da documentação, com a lista de cortes antes de cortar.
