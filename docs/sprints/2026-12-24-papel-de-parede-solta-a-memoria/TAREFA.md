# O papel de parede não segura a memória do PC

Estado: provado fora do PC de uso; falta instalar e conferir no aparelho («O que falta provar no aparelho»).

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

## Causa

São três peças, e as três foram reproduzidas:

1. **O carrossel troca as imagens e o cosmic-bg não fica sabendo.** O `wallpaper.sh` troca o conteúdo da pasta que gira às 07h e às
   18h. O aviso era escrever a configuração inválida e devolvê-la em seguida. Quando o cosmic-bg só lê a segunda, ela é igual à que ele
   tem, e a lista velha continua. Ele também não vigia a pasta: o vigia dele morre ao fim da função que o cria (`watch_source`).
2. **A imagem que não existe deixa a transição pendurada.** Sem imagem não há desenho; sem desenho não há pedido de quadro; sem quadro,
   `finish_fade` nunca roda.
3. **No `54c39c4`, cada transição pendurada fica por cima da anterior.** O `a07580f` (17/12/2026, nº 163) descarta a pendente na troca
   seguinte.

Medido no MeowSystem: às 07:09:06 de 24/12 o carrossel passou para o dia e escreveu «cosmic-bg avisado»; às 07:11 o cosmic-bg já
procurava uma imagem da noite. O diário do `cosmic-greeter` tem 286 trocas para imagem que não existe desde 22/12, todas entre 07h e 18h, cerca
de 12 por hora, que são todas as trocas. O efeito à vista é o papel parado o dia inteiro. Com o `a07580f`, uma transição ficou pendurada
das 08:31 às 08:36, com um bloco de 6.272.520 bytes sem uso, e saiu na troca seguinte.

A saída que some durante a transição também deixa uma órfã no `54c39c4`, uma por vez. Tela cheia por cima não acumula: o compositor
continua mandando quadro.

## Velho e novo, por situação

No nitro-5, com um servidor Wayland próprio, 24 trocas por situação, uma a cada 3 s, 1920x1080 em escala 1,15. Cada célula traz blocos, MB ocupados e
subsuperfícies vivas no fim.

| situação | `54c39c4` | `a07580f` |
|---|---|---|
| normal | 1 / 17 / 0 | 1 / 17 / 0 |
| papel coberto (um quadro a cada 995 ms) | 1 / 17 / 0 | 1 / 17 / 0 |
| sem nenhum quadro | **25 / 207 / 24** | 1 / 17 / 0 |
| sem quadro, e a saída some e volta no fim | **25 / 215 / 24 órfãs** | 1 / 17 / 0 |
| saída some na transição | **25 / 207 / 24 órfãs** | 1 / 8 / 0 |
| saída some na transição, com duas saídas | **28 a 50 / 232 a 415 / 26 a 48** | 2 a 3 / 17 a 25 / até 1 |
| saída some sem transição pendente | 1 / 8 / 0 | 1 / 8 / 0 |
| muda modo e escala a cada troca | 1 / 49 / 0 | 1 / 49 / 0 |
| muda modo e escala, sem quadro | **25 / 247 / 24** | 1 / 50 / 0 |
| camada fechada | 0 / 0 / 0 | 0 / 0 / 0 |
| 12 trocas com as imagens fora da pasta | **13 / 8 / 12** | 1 / 8 / 0 |
| depois que as imagens voltam | 1 / **116** / 0, que não encolhe | 1 / 17 / 0 |

No `cosmic-comp` de verdade (`2a9fa03`, em janela, numa tela virtual do nitro-5), 8 trocas com as imagens fora da pasta levaram o
`54c39c4` de 1 para 9 blocos e deixaram o `a07580f` em 1. Seis trocas com uma janela em tela cheia por cima não acumularam.

A troca de dia e noite com o cosmic-bg de verdade, contando as vezes em que ele ficou com a lista velha: antes do conserto, 2 de 32;
depois, 0 de 80.

## Como se mede

`p=$(pgrep -x cosmic-bg); ls -l /proc/$p/fd | grep -c memfd` dá os blocos; `memory.current` e `memory.swap.current`
do `cosmic-bg.scope` dão o peso de verdade. O ensaio: contar antes e depois de (1) dez trocas de imagem sem mexer nas
saídas, (2) desligar e religar a HDMI-A-1 dez vezes, (3) mudar o modo dela, com o carrossel parado.

## Cura na origem

1. `scripts/wallpaper.sh`: o intervalo muda por um segundo, o cosmic-bg relê, e o valor volta. A releitura é confirmada pelo estado que ele
   grava; sem ela, sai o aviso, e a passada seguinte, dez minutos depois, tenta de novo.
2. `cosmic-bg` no `a07580f`: já está nos três PCs em 24/12.
3. `dados/patches/cosmic-bg-camada-solta-tudo.patch`: solta os objetos pequenos que ainda sobram no `a07580f`. Não é necessário para a
   memória, e nenhum script o aplica.

## A guarda, para não voltar

O doctor confere a memória que o `cosmic-bg` segura (blocos abertos, RAM mais troca) e a versão mínima que tem a cura.
Acima do teto, reinicia só o `cosmic-bg`, pelo PID, e confere que voltou; nunca com jogo aberto. Isso é rede para uma
regressão de versão futura, não é a cura.

## Prova

`tests/papel-memoria.sh` cobre a guarda (um `/proc` de mentira) e a releitura (um leitor de mentira que só vê a última escrita). Com cada
peça arrancada, ele reprova.

## O que falta provar no aparelho

- Depois da troca das 18h e da troca das 07h, nenhuma linha nova «failed to read wallpaper» no diário do `cosmic-greeter`, e o papel muda a cada
  5 minutos durante o dia.
- 24 h de uso com menos de 200 MB no `cosmic-bg.scope`, somando RAM e troca.
- O reinício do `cosmic-bg` pela guarda, que só rodou com `/proc` de mentira.
- Não explicado: os 207 blocos ocupavam cerca de 16 MB cada. As transições sem imagem ficam sem uso até a imagem voltar, e na prova viram um
  bloco só. O processo que os segurava já foi encerrado; a guarda registra blocos e bytes se acontecer de novo.
