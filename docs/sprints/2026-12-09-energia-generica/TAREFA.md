# A energia da máquina é do MeowSystem, para qualquer PC (09/12/2026)

## A decisão (AskUserQuestion, 09/12)
- «Para o mostra e aplica funcionar em qualquer PC que instale o MeowSystem, onde mora a parte que mexe em energia?»
  → «No MeowSystem». Vira a decisão 72 em `docs/DECISOES.md` e uma linha na tabela da `docs/FRONTEIRA.md`, no mesmo
  commit que o código.
- O applet 0.3.0 foi publicado por ela (`7016af1`, pino `4048e54`). O trabalho novo vai em cima dele.

## O que se mediu
- O `aurora-energia` (Ritual, `~/.config/zsh`) só existe nos três PCs da casa; quem instala o MeowSystem sem o Ritual
  não vê o bloco «Máquina» do applet. Ele assume Acer (`acer-wmi-battery`) e a ACAD com esse nome.
- 09/12: a trava do nitro-5 furou (carregou de 70% a 100% com `health_mode=1` lido) depois de um teste com o
  Linuwu-Sense; rearmar (`health_mode` 0 → 1) voltou a segurar: na tomada, 80% «Not charging», corrente 0, carga
  parada por 3 min. O `aurora-energia` não percebeu, porque só escreve quando lê 0.
- Notebooks de outros fabricantes expõem o padrão do kernel `charge_control_end_threshold` (e às vezes o
  `charge_control_start_threshold`); o Acer não, só pelo módulo DKMS `acer-wmi-battery`.
- Medidas e contrato do 0.3.0: `docs/sprints/2026-12-08-energia/ESTADO.md`.

## A cura na origem
1. `scripts/energia.sh` no MeowSystem, com dois verbos, no contrato do 0.3.0 (`chave=valor`, linha ausente = não se
   aplica) mais o valor `bateria=furada`:
   - `estado` (sem root).
   - `aplicar` (root), exposto como o verbo `energia-aplicar` da ponte `scripts/ponte_root.sh` (destino
     `/usr/local/lib/meowsystem/`, regra `49-meowsystem-ponte`), e o `estado` instalado onde o applet acha sem
     depender do clone (ao lado da ponte).
2. Genérico, por detecção, nunca por hostname nem modelo:
   - Tomada: qualquer `power_supply` com `type=Mains` e `online=1`. Bateria: `type=Battery` com `scope` diferente de
     `Device` (mouse e controle não contam).
   - Trava: o padrão do kernel (`charge_control_end_threshold` no alvo; o `start` abaixo do `end`, só se existir);
     senão o `acer-wmi-battery` (`health_mode=1`) onde o módulo estiver carregado; senão `sem-suporte`. Nunca instala
     módulo (DKMS é gesto de quem usa).
   - Trava furada: na tomada, «Charging» com a carga acima do alvo + 1 e a trava lida como ligada → `estado` diz
     `furada`; `aplicar` rearma (desliga e liga) e relê.
   - Boost da NVIDIA: `nvidia-powerd` ligado e habilitado só com bateria e com a unidade instalada.
   - Wi-Fi: economia efetiva desligada na placa conectada (`iw`, senão `iwconfig`). No NetworkManager, primeiro mede a
     configuração efetiva (`NetworkManager --print-config`): se já vale `wifi.powersave=2`, não escreve nada (a regra
     da FRONTEIRA: sem disputa, nada muda); senão um drop-in do Meow.
   - Cabo: EEE desligado onde há suporte.
3. Chaves no `meow.conf` (com `# @`, `# >` e opções, como as outras): `ENERGIA_TRAVA` (`80` padrão, um número de 50 a
   100, ou `nao`), `ENERGIA_GPU_BOOST`, `ENERGIA_WIFI`, `ENERGIA_CABO` (`sim`/`nao`).
4. Quando roda: uma etapa do `install.sh`; o `meow doctor` lê o `estado` e acusa (o `--consertar` aplica); e uma regra
   udev do Meow na troca da tomada (`power_supply`, `Mains`), que é quando a trava fura.
5. Idempotente: a 2ª passada do `aplicar` não escreve nada e não imprime nada.
6. O applet (repositório `meowsystem-performance`, em cima do `7016af1`): lê o `estado` do Meow e chama
   `sudo -n` na ponte com `energia-aplicar`; sem o Meow, cai no `aurora-energia`; sem nenhum, o bloco some. A linha
   da bateria mostra `furada` em alerta. Versão 0.4.0 e o pino.

## Fora deste bloco
- O Ritual (`aurora-energia` nos dois zsh) passar a chamar o do Meow: bloco seguinte, depois deste no ar.

## Como se prova
- `tests/energia.sh` no MeowSystem, com sysfs e comandos falsos: padrão do kernel, Acer, furada e rearme, sem
  suporte, desktop sem bateria (nem toca o nvidia-powerd), cada chave em `nao`, a 2ª passada vazia, o NetworkManager
  que já vale 2 não recebe arquivo, e o verbo da ponte só aceita `energia-aplicar` sem argumento. Cada teste falha se a
  regra for desfeita.
- `cargo test` no applet.
- Em máquina: `estado` e duas passadas de `aplicar` no nitro-5 (Acer), no portátil (Acer) e no desktop (sem bateria).

## Fecho (09/12, 19h55)
No `master` (`0665934`, `3aa10bf`, `ed4a5ed`) e o applet 0.4.0 (`1d7f1a1`). Nos três PCs: `install.sh --etapa
ponte_root,energia`, e duas passadas de `ponte_root.sh energia-aplicar`: a 2ª vazia e rc 0 em todos; o
`99-meowsystem-wifi.conf` antigo saiu nos dois PCs dela (a seção do Ritual já deixava o efetivo em 2); nenhum applet
rodando binário apagado. `estado`: nitro-5 trava80 80% «Not charging», Boost 95/95 W; portátil trava80 80%, Wi-Fi off,
Boost 60/75 W; desktop Wi-Fi off, sem bateria nem Boost.
Fica para o bloco seguinte: o `aurora-energia` do Ritual (nos dois zsh) chamar o `energia.sh` do Meow; o doctor diz
que as quatro chaves `ENERGIA_*` faltam no `meow.conf` de quem já tinha (valem os padrões; o `--consertar` as põe).
