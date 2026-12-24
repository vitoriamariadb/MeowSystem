# O papel de parede não segura a memória do PC

Estado: em curso. A causa está no código; falta reproduzir fora do PC de uso e pôr a guarda.

## Medido (24/12/2026, MeowSystem, cosmic-bg 1.12.0~1795549960~24.04~54c39c4)

- Com 51,8 h de pé, o `cosmic-bg` segurava 3,3 GB: 207 blocos `memfd:smithay-client-toolkit` ainda abertos. Desses
  3,3 GB, 3266 MB estavam na troca e 43 MB na RAM. O próprio processo mostrava só 22 MB: a conta comum (`ps`, monitor
  do sistema) não acusa.
- Os maiores blocos que se viram: um de 33.177.600 bytes e três de 16.588.800. Os três têm a mesma hora, 02:25 de 24/12.
- A sessão tem duas saídas, DP-1 e HDMI-A-1 (projetor). O carrossel troca a cada 300 s
  (`rotation_frequency: 300`, `sampling_method: Random`, `transition_duration: 500`).
- Encerrado pelo PID (SIGTERM), a `cosmic-session` o reabriu em menos de 4 s, sem fechar o jogo aberto. A troca livre
  foi de 13,8 para 17,2 GB e a memória disponível, de 1,9 para 3,9 GB. O processo novo nasce com 1 bloco.

## O que já se descartou

- O `meow-wallpaper.timer` (15 min) não reescreve a configuração: `all` e `output.*` são de 23/12 18:03, e ele rodou
  oito vezes ou mais só na madrugada de 24/12.
- Um bloco por troca de imagem não fecha a conta: 51,8 h a 300 s dão cerca de 620 trocas por saída, contra 207 blocos.

## Causa (lida no fonte do cosmic-bg)

A troca com transição (`transition_duration: 500`) nasce numa superfície nova, com um bloco do tamanho da tela, e só
termina quando o compositor pede o próximo quadro dela (`frame` em `src/main.rs`). Sem esse pedido, `finish_fade` nunca
roda, e a troca seguinte empilha outra superfície por cima. O projeto de cima curou em `a07580f` (17/12/2026, «stop
leaking a frame per rotation tick while outputs are blanked», nº 163): havendo transição pendente, ela é descartada e
a camada de baixo é redesenhada no lugar. O MeowSystem estava em `54c39c4`, uma versão antes; o nitro-5 já está nela.

Aqui a tela nunca apaga por tempo ocioso (`screen_off_time: None`) e a única saída é a HDMI-A-1. Falta medir qual
situação corta o pedido de quadro: projetor desligado ou noutra entrada, saída que sai e volta, ou papel de parede
todo coberto por uma janela em tela cheia. Com o jogo aberto, a troca das 04:55 terminou sem sobrar bloco.

## Como se mede

`p=$(pgrep -x cosmic-bg); ls -l /proc/$p/fd | grep -c memfd` dá os blocos; `memory.current` e `memory.swap.current`
do `cosmic-bg.scope` dão o peso de verdade. O ensaio: contar antes e depois de (1) dez trocas de imagem sem mexer nas
saídas, (2) desligar e religar a HDMI-A-1 dez vezes, (3) mudar o modo dela, com o carrossel parado.

## Cura na origem

1. Provar com os dois binários (o velho e o do `a07580f`) que o velho acumula e o novo não, em cada situação acima.
2. Atualizar o `cosmic-bg` no MeowSystem e no Meow-portatil.
3. Se alguma situação ainda acumular no novo, o patch vai para `dados/patches/` e o relato para o projeto de cima.

## A guarda, para não voltar

O doctor confere a memória que o `cosmic-bg` segura (blocos abertos, RAM mais troca) e a versão mínima que tem a cura.
Acima do teto, reinicia só o `cosmic-bg`, pelo PID, e confere que voltou; nunca com jogo aberto. Isso é rede para uma
regressão de versão futura, não é a cura.

## Prova

- Depois de dez saídas e voltas da HDMI-A-1 e dez trocas de imagem, os blocos voltam ao número do começo; antes da
  cura, sobem.
- 24 h de uso com menos de 200 MB no `cosmic-bg.scope`, somando RAM e troca.
- `tests/todos.sh` verde, com teste do doctor num `/proc` de mentira: acima do teto reinicia, abaixo não, com jogo não.
