# Desempenho de verdade, trava de 80% e rede sem economia (08/12/2026)

Pedido do André no nitro-5, sobre o brief da sessão do desktop. Decisões dele (AskUserQuestion, 08/12 21h):
- o applet do Desempenho **mostra e aplica**: o ajuste mora num comando do Ritual em `/usr/local/bin`, liberado
  por sudoers; o applet só o chama ao escolher Desempenho (a FRONTEIRA fica de pé);
- quem coordena faz os três PCs daqui (nitro-5), por ssh;
- DKMS novo: medir e trazer a proposta antes.

## Medida de 08/12 21h24 (só leitura; `~/.cache/meow-leva/energia-0812/antes-*.txt` no nitro-5)
- Bateria: os DOIS notebooks já têm `acer-wmi-battery` por DKMS e `health_mode=1`. O portátil parado em 80% com
  corrente 0 é a trava. O nitro-5 em 100% «Full»: a trava não descarrega, só para de carregar abaixo de 80%.
- Portátil: o limite real da CPU é o `intel-rapl-mmio` (PL1 55 W, PL2 115 W); o `intel-rapl` (200/115) é ignorado.
  thermald e nvidia-powerd ativos. GPU: 60 W aplicado, 75 W de teto.
- nitro-5: `platform_profile` oferece `performance` (o portátil recusa); nvidia-powerd inativo; GPU 60 W de 95.
- Desktop: sem perfil de plataforma; GPU 115 W de 115. Já no teto.
- Wi-Fi: economia off no desktop e no portátil; on no nitro-5 com a placa desconectada (ele usa cabo USB).
- Cabo: sem EEE, runtime `on`, USB autosuspend -1, sem TLP nos três.

## Próximo passo, na ordem
1. CI verde do `4c9671b`: `meow atualizar` nos três.
2. Desempenho: stress-ng 20 threads 30 s, antes e depois, em cada mudança (portátil: MMIO PL1 e thermald;
   nitro-5: `platform_profile=performance` e nvidia-powerd).
3. Bateria: provar que a trava volta no boot (onde mora o `health_mode=1` em cada PC) e registrar no self-heal.
4. Wi-Fi e cabo: régua no self-heal que acusa economia ligada ou EEE de volta.
5. Applet: linhas de estado e o comando do Ritual que aplica.

## Medido depois (08/12, 21h30)
- Carga de base, stress-ng 20 threads 30 s (`carga.sh`): desktop 558148 ops, 3943 MHz, 90 °C, 111 W; nitro-5 307328,
  3780 MHz, 100 °C, 44 W; portátil 960336, 3820 MHz, 100 °C, 86 W. O teste de 30 s não passa da janela de 56 s do
  PL1 do portátil: para o sustentado, repetir com 120 s.
- nitro-5: `platform_profile=performance` dá EIO, como no portátil (os dois com `predator_v4=Y`). A CPU dele está
  limitada por calor (100 °C a 44 W), não por software.
- nitro-5: `nvidia-powerd` ligado à mão (`systemctl start`, ainda não `enable`): o limite aplicado da RTX 3050 foi de
  60 W para 91,86 W (teto 95). O «ERROR ... Dynamic Boost DC controller» vale só na bateria.
- Portátil: `nvidia-powerd` já ativo; limite parado 60 W de 75. Falta uma carga de GPU para ver se o Boost sobe.

## Próximo passo
1. Escolher a carga de GPU curta (glmark2, vkmark ou outro já instalado) e medir nos dois notebooks.
2. Portátil: 120 s antes; depois PL1 do `intel-rapl-mmio` 55 → 90 W e o thermald parado; 120 s de novo.
3. nitro-5: `enable` do nvidia-powerd pelo Spellbook (self-heal), com a régua que acusa se cair.

## Portátil, sustentado de 120 s (08/12, 21h40)
| estado | bogo ops | MHz | temp. | pacote |
|---|---|---|---|---|
| como estava (PL1 MMIO 55 W, thermald) | 3500359 | 3508 | 100 °C | 65 W |
| PL1 MMIO 90 W, thermald | 3437440 | 3442 | 100 °C | 61 W |
| PL1 MMIO 90 W, sem thermald | 3443244 | 3455 | 100 °C | 61 W |
Conclusão: nenhum limite de software segura a CPU; o teto é térmico (100 °C, PROCHOT). As duas mudanças foram
desfeitas (o thermald, ao voltar, pôs o PL1 em 65 W sozinho). O ganho de CPU só viria de mais ventilação: os dois
Acer expõem só `fan*_input` (sem `pwm`); controlar a ventoinha pede o Linuwu-Sense (DKMS). Proposta para levar a
ela (portátil) e ao André (nitro-5), com o custo de um módulo de fora a cada kernel.

## O que fica de ganho medido até aqui
- nitro-5, GPU: nvidia-powerd ligado, limite aplicado 60 → 91,86 W. Falta o `enable` no Spellbook e a carga de GPU.

## O contrato entre o applet e o Ritual (decidido 08/12, 22h)
O comando é do Ritual (`/usr/local/bin` é da Aurora) e existe igual nos dois repositórios do zsh:
`/usr/local/bin/aurora-energia`.
- `aurora-energia estado` (sem root, só lê sysfs, nmcli e systemctl; sai 0 sempre; uma linha `chave=valor` cada,
  linha ausente = não se aplica a esta máquina):
  - `bateria=trava80|livre|sem-suporte` (sem bateria: linha ausente). trava80 = `health_mode` do acer-wmi-battery em 1.
  - `bateria_carga=<0-100>` e `bateria_status=<status do power_supply>`.
  - `wifi=off|on|desconectado` (economia efetiva da placa conectada; sem placa: ausente). `wifi_placa=<interface>`.
  - `cabo=<velocidade em Mb/s>|desligado` e `cabo_eee=off|on|sem-suporte` (sem placa de cabo: ausente).
  - `gpu_boost=on|off` (nvidia-powerd ativo; sem o serviço instalado: ausente) e `gpu_limite=<aplicado>/<teto> W`.
- `sudo -n aurora-energia aplicar` (root, liberado sem senha só para este verbo por
  `/etc/sudoers.d/49-aurora-energia`): idempotente; a 2ª passada não muda nada. Liga o `health_mode=1` onde há o
  módulo; liga e habilita o nvidia-powerd onde o serviço existe; desliga a economia do Wi-Fi conectado (`iw` ou
  `iwconfig ... power off`); desliga o EEE do cabo onde há suporte. Imprime uma linha por mudança feita e sai 0;
  sai 1 se algo falhou.
O applet chama `aplicar` ao escolher Desempenho e lê `estado` ao abrir o menu. O self-heal do Ritual roda `aplicar`
a cada passada (é a régua: o que voltar, ele desfaz e diz).

## Fecho de 08/12, 22h10
| PC | instalado | `aurora-energia estado` | 2ª passada |
|---|---|---|---|
| nitro-5 | MeowSystem 85ab6f3 (applet 0.3.0 rodando); aurora-energia e sudoers à mão da worktree do Spellbook | trava80, 100% Full, Wi-Fi desconectado, cabo 1000 sem EEE, Boost on 95/95 W | `aplicar` vazio, rc 0 |
| MeowSystem | MeowSystem 4c9671b (applet 0.2.2); zsh 592eb22, self-heal v3.99 | Wi-Fi off, cabo desligado | sem linha de energia |
| Meow-portatil | MeowSystem 4c9671b (applet 0.2.2); zsh 592eb22 | trava80, 80% Charging, Wi-Fi off, cabo 1000 sem EEE, Boost on 60/75 W | sem linha de energia |

Ganho medido: só a GPU do nitro-5 (limite 60 → 95 W, nvidia-powerd habilitado). CPU dos dois Acer: teto térmico, sem
trava de software (tabela acima). Bateria: a trava já existia nos dois (acer-wmi-battery, DKMS); o `aplicar` a religa.

## Pendências
1. Spellbook: feito 08/12 22h20. `main` em c42de89 (fast-forward), as edições sem commit do André reaplicadas por
   cima sem conflito (cópia em `~/.cache/meow-leva/energia-0812/spellbook-sujo-antes-do-merge/`); bootstrap rc 0;
   watchdog duas vezes, sem linha «energia:».
2. Applet 0.3.0 no desktop e no portátil: chega com o CI verde do 85ab6f3 e o `meow atualizar` de hora em hora.
3. Os commits do applet foram re-autorados com a identidade dela (o gancho de push do repositório só aceita a dela),
   a pedido do André. Item na fila para ela saber.
4. Gabarito do Andromeda (3ed0470/592eb22) absorveu a deriva do autosync (`topgrade.toml`, `claude.slice`), que já
   deixava `tests/maquinas.py` vermelho no main.
5. Ventilação: proposta do Linuwu-Sense (DKMS) para os dois Acer, por decidir.
6. Carga de GPU real (glmark2 ou vkmark) para provar o Boost sob carga.

## Achado de 08/12 22h25: o install troca o binário do applet e não o reinicia
No nitro-5, depois do install do 85ab6f3, a barra seguia com o mostrador antigo: o applet rodando era o binário de
19h50, já apagado (`/proc/<pid>/exe ... (deleted)`), com os ícones carregados antes da vela. Matar os dois processos
fez o `cosmic-panel` subir o 0.3.0, e a vela apareceu. A cura na origem: o `extensoes_build.sh` (ou a etapa do
install que troca o binário) reinicia o applet cujo binário mudou. Sem prova escrita ainda; vira tarefa do próximo
bloco. Nos PCs dela, o applet também fica velho até o próximo login ou reinício do painel.

## Ventoinha (Linuwu-Sense): proposta, sem instalar
O Linuwu-Sense substitui o `acer_wmi` do kernel (põe o dele na lista negra) para dar controle de ventoinha. Nos dois
Acer a trava de 80% hoje vem do `acer-wmi-battery`, outro módulo DKMS no mesmo barramento WMI. Antes de instalar:
provar que os dois convivem (ou que o limitador de bateria do Linuwu substitui o `acer-wmi-battery`), que o
`platform_profile` e o `predator_v4` seguem, e medir o ganho com o mesmo stress-ng de 120 s. O nitro-5 é do André;
o portátil é dela.

## Linuwu-Sense no nitro-5, testado e desfeito (08/12, 22h50)
Módulo compilado à parte (`~/.cache/meow-leva/energia-0812/linuwu/`, commit 4483b6c), carregado com `insmod
nitro_v4=1` no lugar do `acer_wmi`, só até o boot; nada em `modprobe.d` nem no DKMS. Convive com a trava
(`health_mode` seguiu 1). Neste modelo (AN515-47) ele oferece `quiet`, `balanced` e `balanced-performance`, também na
tomada: não há Performance nem Turbo. Sustentado de 120 s, na tomada:
| estado | bogo ops | MHz | temp. | pacote |
|---|---|---|---|---|
| `acer_wmi`, balanced-performance | 1504625 | 3827 | 100 °C | 44 W |
| Linuwu, balanced-performance, ventoinha automática | 1372569 | 3782 | 100 °C | 42 W |
| Linuwu, balanced-performance, ventoinha 100% | 1409964 | 3773 | 100 °C | 43 W |
A ventoinha automática já gira perto do máximo (~7700 rpm) sob carga. Conclusão: sem ganho; não instalar no nitro-5.
As medidas de 120 s de antes das 22h40 foram na bateria (ACAD=0, 25 W) e não valem para comparar.
O portátil (ANV15-52) tem suporte próprio no Linuwu (PR #147) e pode ter Turbo: testar lá é decisão dela.

## O applet 0.3.0 saiu do GitHub (08/12, 22h55)
A pedido do André, os dois commits com a autoria dela (6d8e646, 7016af1) saíram do `main` do meowsystem-performance
(force-with-lease de volta ao 096581f) e ficaram na branch `energia-da-maquina` do clone do desktop dela, com a nota
`NOTA-energia-da-maquina.md` na raiz do clone. O pino volta ao 0.2.2. O nitro-5 segue com o 0.3.0 instalado até o
próximo install.

## A trava do nitro-5 furou depois do teste do Linuwu (09/12)
Ontem às 22h50 o nitro-5 estava em 70% carregando; hoje em 100% «Full», com `health_mode=1` lido. A trava vem do
`acer-wmi-battery` desde 09/11 (Aurora 3.2) e funcionava. Causa provável: o Linuwu-Sense, ao carregar, disse «State
file not found, loading defaults» com `battery_limiter=0`, e desligou a trava no firmware por outro caminho, sem que a
leitura do `acer-wmi-battery` mudasse. Rearmada às 09/12 com `health_mode` 0 → 1 (o kernel registrou «disabled» e
«enabled health mode»). Prova que falta: descarregar abaixo de 80%, ligar na tomada e ver parar em 80%.
Cura na origem a fazer: o `aurora-energia` (os dois repositórios) trata «carregando acima de 81% com health_mode=1»
como trava furada: `estado` diz `bateria=furada` e `aplicar` rearma (0 → 1). Hoje ele só escreve quando lê 0.
