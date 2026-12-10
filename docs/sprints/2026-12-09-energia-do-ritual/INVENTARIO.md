# Energia e desempenho nos dois zsh: o inventário para trazer ao MeowSystem (09/12/2026)

Pedido de quem usa: «o que for do Spellbook ou da Aurora [de energia] traremos para o nosso mod». Base: decisão 72
(`docs/DECISOES.md`), `docs/sprints/2026-12-09-energia-generica/TAREFA.md`, `docs/FRONTEIRA.md`, `scripts/energia.sh`.
Só leitura: nenhum arquivo dos dois zsh nem dos PCs foi mudado.

Fontes lidas: Spellbook-OS em `~/.config/zsh` (árvore viva do nitro-5, `main` c42de89 com edições sem commit) e o
Andromeda-OS em `~/Espelhos/zsh-andromeda` (`git pull` em 09/12, cabeça 592eb22). Estado real medido sem sudo: no
nitro-5 (local), no `maria` (desktop MeowSystem, B450M S2H, Ryzen, RTX 4060) e no `portatil` (Meow-portatil, Acer
Nitro ANV15-52, i9-13900H, RTX 4060 Laptop).

Abreviações: **SB** = Spellbook (`~/.config/zsh`), **AN** = Andromeda (`~/Espelhos/zsh-andromeda`), **SH** =
`AN:scripts/ritual-aurora-self-heal.sh`, **RA** = `SB:aurora/aurora-root-apply`, **WD** =
`SB:aurora/aurora-watchdog-check.sh`.

## Achados que mudam o plano

1. **O MeowSystem não tem gatilho no boot.** O `energia.sh aplicar` roda no `install.sh`, no `--consertar` e na regra
   `49-meowsystem-energia` (só `ACTION=="change"` da tomada). Hoje quem o cobre no boot e de hora em hora é o Ritual
   (RA §13 no boot, WD a cada 15 min, SH a cada hora chamando o `aurora-energia`). O EEE do cabo e o limite do padrão
   do kernel (`charge_control_end_threshold`) não sobrevivem ao boot na maioria das máquinas. Tirar o Ritual antes disso
   abre a janela.
2. **A trava do Acer sobrevive ao boot por um arquivo que nenhum repositório versiona.** No nitro-5, a pasta
   `SB:aurora/acer-wmi-battery/` e a `99-aurora-bateria.rules` estão **fora do git** (`??`), e o modo bateria do RA
   e do WD (Aurora 3.2, 09/11) está **sem commit** (` M`). No portátil o módulo e o `enable_health_mode=1` foram postos
   à mão (o CHANGELOG do AN o diz). É o `modprobe.d` com `enable_health_mode=1` que religa a trava no boot nos dois Acer.
3. **O applet do Meow briga com o Ritual pelo perfil.** O applet troca o perfil do `system76-power` pelo D-Bus; no
   nitro-5 o WD trata qualquer perfil diferente de `performance` (na tomada) como desvio e o desfaz em até 15 min;
   no portátil o `nitro-profiled` repõe `performance` a cada troca da tomada.
4. **O `platform_profile` mente.** Nos dois Acer ele anuncia `performance`, mas a escrita dá EIO (medido 08/12 nos
   dois); o teto real é `balanced-performance`. Quem aplicar precisa conferir pela leitura, nunca pelo rc.
5. **Há um terceiro dono de energia na casa: o Hefesto** (fora dos dois zsh). Ele escreve `usbcore.autosuspend=-1`,
   as regras `81-hefesto-usb-*`, o `hefesto-wifi-powersave.conf` (só rtw88) e, no portátil,
   `hefesto-desempenho-nvidia.conf` (`NVreg_DynamicPowerManagement=0x00`) e `snd_hda_intel power_save=0`.

## A tabela

| item | repositório e arquivo | o que faz (medido ou lido) | em que PC vale (e por quê: hardware, gosto) | já existe no MeowSystem? | destino proposto |
|---|---|---|---|---|---|
| 1. Comando `aurora-energia` (`estado`/`aplicar`) e o teste | SB:`aurora/aurora-energia`, `aurora/tests/energia.sh`; AN:`scripts/aurora-energia`, `tests/energia.sh`, `install.sh` `_step_energia` | Lido: trava do `acer-wmi-battery` (só escreve quando lê 0, não vê a trava furada), `nvidia-powerd` com bateria, Wi-Fi e EEE. Os dois só diferem no drop-in do NetworkManager (`99-aurora-ultra-wifi.conf` × `zz-aurora-wifi-powersave.conf`). Medido 09/12: no portátil e no desktop o `estado` dele e o do Meow saem idênticos | Os três (o applet cai nele sem o Meow) | Sim, superconjunto: `scripts/energia.sh` (padrão do kernel, rearme da furada, precedência do NetworkManager) | **apagar**, depois do bastão (§d). Duplicado: prova é o `estado` idêntico nos dois PCs dela |
| 2. Sudoers do `aurora-energia` | SB:`aurora/sudoers-aurora-energia`; AN:`scripts/49-aurora-energia` → `/etc/sudoers.d/49-aurora-energia` | Libera `sudo -n aurora-energia aplicar` sem senha | Os três | Sim: `49-meowsystem-ponte`, verbo `energia-aplicar` | **apagar** junto com o 1 |
| 3. Régua periódica de energia | SB: RA §13 (boot) e WD bloco 3.4 (15 min); AN: SH v3.99 (1 h) | Roda `aurora-energia aplicar` e loga o que mudou | Os três | Não: o Meow só roda no install, no `--consertar` e na troca da tomada | **MeowSystem genérico**: unidade de sistema do Meow no boot (e na subida da rede, para o EEE). Até lá o Ritual chama o `energia.sh` do Meow no lugar do seu (§c, bloco 1) |
| 4. Economia do Wi-Fi no NetworkManager (Spellbook) | SB:`aurora/99-aurora-ultra-wifi.conf`, RA §9b e §10, `aurora-bootstrap.sh` 320–344, WD, `functions/aurora-self-heal.zsh` 83–87 | `[connection] wifi.powersave=2` e **renomeia o arquivo do pacote** `default-wifi-powersave-on.conf` para `.bak-aurora-ultra` (medido: assim está no nitro-5) | nitro-5 (o Wi-Fi fica desconectado, ele usa cabo USB) | Sim: o Meow mede o efetivo e só põe o `zz-meowsystem-wifi-powersave.conf` se não vale 2 | **apagar**, com bastão. O `.bak` do arquivo do pacote fica como está; o `zz-meowsystem` vence o `default-` pela ordem do `conf.d` |
| 5. Economia do Wi-Fi no NetworkManager (Andromeda) | AN:`scripts/zz-aurora-wifi-powersave.conf`, SH v3.98 | `[connection.aurora-wifi-powersave] match-device=type:wifi wifi.powersave=2` | Desktop e portátil (o `default-wifi-powersave-on.conf` do Pop está presente nos dois) | Sim. É por causa deste arquivo que o Meow mediu 2 e não escreve nada lá | **apagar**, com bastão: sem ele o efetivo cai para 3 nos dois PCs dela até o Meow passar |
| 6. Módulo `acer-wmi-battery` (DKMS) e o `enable_health_mode=1` | SB:`aurora/acer-wmi-battery/` (fora do git): `acer-wmi-battery-apply.sh` (clone pinado em 9f90d75, `dkms install`), `dkms.conf`, `modules-load.conf`, `modprobe.conf`; portátil: posto à mão (nenhum repositório) | Dá a trava de 80% nos Acer, que não expõem `charge_control_end_threshold`. Medido: DKMS instalado nos dois Acer, `health_mode=1` | nitro-5 e portátil (hardware: Acer com WMI 79772EC5) | Em parte: o Meow usa o módulo se estiver carregado e nunca o instala | **gesto de quem usa** (instalar o DKMS). O `enable_health_mode=1` do `modprobe.d` some quando o item 3 existir (o Meow religa no boot). Decisão D3 |
| 7. Aviso de bateria sem trava | SB:`functions/aurora-self-heal.zsh` 236–240 | Acusa `health_mode != 1` e manda rodar o `acer-wmi-battery-apply.sh` | nitro-5 | Sim: o doctor acusa `bateria=livre` e `furada` | **apagar** depois do item 6 decidido |
| 8. Gatilho da tomada do Spellbook | SB:`aurora/99-aurora-bateria.rules` (fora do git; instalada em 09/11) | Na troca da `ACAD`, `systemctl restart aurora-root` (reaplica o perfil do item 9) | nitro-5 | Sim, para a trava: `49-meowsystem-energia` | **apagar** quando o item 9 migrar (o gatilho do Meow passa a servir os dois) |
| 9. Perfil do `system76-power` pela tomada | SB: RA §1 e o modo bateria (sem commit), WD; AN: `ritual-aurora-root.service` passo 1 (desktop), `nitro/nitro-profiled` `on_ac_change` (portátil) | Na tomada força `performance`; na bateria `battery` (nitro-5) ou `balanced` (portátil). Medido: os três em «Performance» agora | Os três; o valor da bateria é gosto de cada um | Não. O applet do Meow troca o perfil, e o Ritual o desfaz (achado 3) | **MeowSystem genérico**, com chave (detecção: `system76-power`, senão `power-profiles-daemon`). Decisão D1 |
| 10. Governor e EPP | SB: RA §2 e §3, WD; SB:`aurora-bootstrap.sh` `cpufreq.default_governor=performance` (cmdline) | Governor `performance`/`powersave` e EPP `performance`/`balance_performance`/`balance_power` pela tomada e pelo modo COOL. Medido: os três em `performance`/`performance` | nitro-5 (os outros dois chegam lá pelo `system76-power`) | Não | **MeowSystem genérico**, dentro do perfil do item 9 (sysfs `cpufreq`, vale para `amd-pstate` e `intel_pstate`). O parâmetro do cmdline entra na D4 |
| 11. Boost da CPU | SB: RA §8, WD, `aurora-postboot-validate.sh` | `cpufreq/boost=1` | nitro-5 (AMD; no Intel o equivalente é `intel_pstate/no_turbo=0`, medido 0 no portátil) | Não | **MeowSystem genérico**, dentro do item 9 |
| 12. Velocidade máxima presa pelo `system76-power` | AN:`scripts/nitro/nitro-profiled` `unlock_freq` | Bug do `system76-power`: o perfil Battery baixa `scaling_max_freq` a 50% e não devolve. Medido no journal do portátil, 08/12: «velocidade máxima destravada em 20 núcleos» | Qualquer PC com `system76-power` que passe pelo Battery | Não | **MeowSystem genérico** (`scaling_max_freq` < `cpuinfo_max_freq` fora do perfil Battery) |
| 13. Perfil da plataforma (`platform_profile`) | SB: RA §11 (`balanced-performance` na tomada, `balanced` na bateria), WD; AN:`nitro-profiled` `sync_profile` (Performance→`balanced-performance`, Balanced→`balanced`, Battery→`low-power`) | Muda a curva da ventoinha e o limite do firmware. `performance` dá EIO nos dois Acer (achado 4). Medido: os dois em `balanced-performance`; o desktop não tem | nitro-5 e portátil (hardware) | Não (o applet só lê) | **MeowSystem por detecção de hardware** (`/sys/firmware/acpi/platform_profile`, com o maior da lista que a leitura confirmar), dentro do item 9. Depende do item 14 nos Acer |
| 14. `acer_wmi predator_v4=1` | SB:`aurora/acer_wmi-predator.conf`; AN:`scripts/nitro/acer-nitro.conf` (mesma linha, nomes diferentes) | Sem ele o `acer_wmi` não expõe `platform_profile` nem o RPM das ventoinhas. Medido `Y` nos dois Acer | nitro-5 e portátil (Acer Nitro/Predator) | Não | **gesto de quem usa** (opção forçada de módulo, vale só no boot; num Acer sem a interface o efeito é desconhecido). Decisão D2 |
| 15. Persistência da NVIDIA | SB: RA §9 (`nvidia-smi -pm 1`), WD; AN:`scripts/nitro/10-nitro-persistence.conf` (drop-in do `nvidia-persistenced`) | CUDA começa sem atraso; a GPU não dorme entre usos. Medido: Enabled no portátil e no nitro-5, Disabled no desktop | nitro-5 e portátil (gosto: CUDA) | Não | **MeowSystem por detecção de hardware** (`nvidia-smi`), com chave. Decisão D1 |
| 16. `nvidia-powerd` reafirmado no portátil | SH, bloco `for _nitro_unit in nitro-profiled nvidia-powerd` | `enable --now` se parado | portátil | Sim (`ENERGIA_GPU_BOOST`) | **apagar** a metade do `nvidia-powerd`; a do `nitro-profiled` segue o item 9 |
| 17. Modo COOL e o `aurora-switcher` | SB:`aurora/aurora-switcher`, `units/aurora-switcher.{service,timer}`, `aurora-thermal-apply.sh` §5b, RA (sentinela `/run/aurora/allow-powersave`), WD, `functions/termico.zsh` `cool`/`perf` | Com a sentinela: governor `powersave` e EPP por carga a cada 10 s (BASE `balance_performance`, PERF `performance`). Sem ela sai na hora. Medido: o timer roda, a sentinela não existe (modo PERF) | nitro-5 (gosto do André) | Não | Decisão D5 |
| 18. Laudo de «CPU presa» | SB: RA §12 (`/run/aurora/ppt.status`, reaplica o `platform_profile`), WD, `functions/aurora-self-heal.zsh` 210–213 | Nasceu do `ryzenadj` travando a SMU (28/10, 03/11). O `ryzenadj` saiu em 03/11 e a guarda `aurora/tests/sem-ryzenadj.sh` o mantém fora. Journal do `aurora-root` (que só começa em 05/12): 0 «CPU presa», 5 «PERF stock» | nitro-5 | Não | **apagar**, com a prova a completar: o journal só cobre desde 05/12; confirmar no `/var/log` ou deixar 30 dias sem ocorrência antes |
| 19. NBFC (ventoinha pelo EC) | SB:`aurora-thermal-apply.sh` §2–§5 (compila do GitHub, `ec_sys write_support=1` em `modprobe.d` e `modules-load.d`), `nbfc/Acer Nitro AN515-47 Aurora.json` (curva ULTRA: piso 60%, 100% aos 65 °C), WD (reinicia o serviço), `functions/aurora-self-heal.zsh` 201–204 | Ventoinha sempre agressiva. Medido 08/12: a CPU para em 100 °C por calor, e a ventoinha automática já gira perto do máximo; o Linuwu com 100% não ganhou nada | nitro-5 (hardware: registradores do EC deste modelo; gosto: ruído não importa) | Não | **gesto de quem usa** (instalar NBFC e liberar escrita no EC). A curva é dado do modelo e gosto do André: **fica no Ritual** do Spellbook. Decisão D6 |
| 20. Ventoinhas da placa-mãe no máximo | AN:`scripts/it87-aurora.conf` (`force_id=0x8620`), `it87-modules.conf`, `aurora-fan-ultra.{sh,service}`, SH v3.28; o cmdline `acpi_enforce_resources=lax` (SH) | Força o `it87` num IT8686E que o kernel não conhece e fixa as 4 PWM em 255, conferindo no tacômetro (polaridade pode vir invertida). Medido: ativo no desktop | Desktop (hardware: B450M S2H; gosto dela: «no ultra, incluindo as fans») | Não | **gesto de quem usa** (ID de chip forçado e parâmetro de kernel que relaxa o ACPI) e **fica no Ritual**. Decisão D6 |
| 21. Máscara do `thermald` | SB:`aurora-thermal-apply.sh` §6, `functions/aurora-self-heal.zsh` 216–218 | Desliga e mascara o `thermald` («no-op em AMD») | nitro-5 | Não | **apagar**. Prova: no desktop AMD, sem máscara, o `thermald` fica `enabled/inactive` (a unidade não sobe em AMD); no portátil Intel ele roda e mexe no PL1, e pará-lo não deu ganho (medido 08/12). O Meow não deve mascará-lo |
| 22. Periféricos sempre ligados (USB, SATA, xHCI, GPU PCI) | AN:`scripts/99-usb-kill-autosuspend.rules`, `99-storage-no-link-pm.rules`, `restore-storage-pm.sh` + `system76-power-restore-storage-pm.conf`, `ritual-aurora-root.service` passos 3–7, SH `validate_power_state` (inclui `0000:0a:00.{0,1}`); a `99-usb-kill-autosuspend.rules` também está instalada no nitro-5 desde 09/04 sem fonte no SB | USB `power/control=on` e `autosuspend=-1`, SATA ALPM `max_performance`, xHCI e a RTX `on`. Cura de recarga de controle e pendrive que o `system76-power` derrubava. Medido no desktop: 15 USB `on`, 4 SATA `max_performance` | Desktop (hardware e defeitos medidos lá; no notebook custa bateria). O Hefesto já cobre parte (achado 5) | Não | Decisão D4 |
| 23. Regra USB no `change` | AN:`scripts/99-usb-power-change.rules` | Desativada desde 23/06/2026 (amplificava a tempestade do DualSense); a linha do SH está comentada | Nenhum | Não | **apagar**. Prova: não está em `/etc/udev/rules.d` do desktop (medido) e nenhuma linha ativa a instala |
| 24. Parâmetros de energia no cmdline | SB:`aurora-bootstrap.sh` `KERNELSTUB_PARAMS` (`amd_pstate=active`, `cpufreq.default_governor=performance`, `pcie_aspm=off`, `nvme_core.default_ps_max_latency_us=0`), `aurora-postboot-validate.sh`; AN: SH `ensure_kernel_option "pcie_aspm=off"` (desktop). Sem dono nos dois zsh: `pcie_port_pm=off` e `nvme_core...=0` no desktop, `usbcore.autosuspend=-1` (Hefesto) | ASPM do PCIe desligado, NVMe sem estado de economia, governor `performance` desde o kernel | nitro-5 e desktop (gosto «sempre na tomada»; o portátil tirou de propósito: «custam bateria») | Não | Decisão D4. Mexer no `kernelstub` é escrever no carregador de boot |
| 25. Runtime PM da NVIDIA e suspensão do COSMIC | SB:`aurora/aurora-suspend-nvidia-apply.sh` (`NVreg_DynamicPowerManagement=0`, sombra do `nvidia-runtimepm.conf`, `update-initramfs`, `CosmicIdle suspend_on_*_time=None`) | Cura do page flip quebrado ao acordar num notebook muxless com o HDMI na RTX | nitro-5 (hardware e driver 580) | Não | **fica no Ritual**: é contorno de defeito do driver medido num PC, e o Hefesto já é dono do mesmo parâmetro no portátil; um terceiro dono seria a disputa que a FRONTEIRA proíbe. Os tempos do `CosmicIdle` são de quem usa |
| 26. Deep LPS do rtw88 | AN:`scripts/aurora-rtw88-lps.conf` (`disable_lps_deep=y`), SH v3.96 | Medido `Y` no desktop | Desktop (Archer T3U USB) | Não | **fica no Ritual** por ora. O Hefesto afirma que o deep PS nunca engaja em USB (`rtw_usb_deep_ps` vazia): se a fonte do kernel 7.2 confirmar, vira **apagar** |
| 27. Modo USB do Wi-Fi pela banda | AN:`aurora-wifi-usb-banda.{sh,service}`, `91-aurora-wifi-usb-banda`, `aurora-rtw88-banda.conf` | Troca USB 2.0/3.0 do Archer pela banda | Desktop | Não | **fica no Ritual**: estabilidade de uma placa, não economia |
| 28. `disable_clc` do MT7922 | SB:`aurora/aurora-wifi-mt7922`, `99-aurora-wifi-mt7922` | Contorna NULL pointer do `mt7921e` | nitro-5 | Não | **fica no Ritual**: defeito de driver, não energia |
| 29. `acer-ucsi` (DKMS) | SB:`aurora/acer-ucsi/`, `functions/aurora-self-heal.zsh` 229–234 | Patch de reset do PPM do USB-C | nitro-5 | Não | **fica no Ritual**: patch de driver, gesto já feito |
| 30. Caixa-preta elétrica, freio do NVMe | AN:`aurora-energia-vigia.{sh,service}`, `aurora-nvme-guarda.{sh,service}` | Tensões da fonte a cada falha; `io.max` quando o controlador do SSD esquenta | Desktop | Não | **fica no Ritual**: forense e freio de um SSD, não política de energia |
| 31. `gamemode.ini` | AN:`scripts/gamemode.ini` | Governor `performance` e PowerMizer enquanto um jogo roda (`gamemode` instalado no desktop) | Desktop | Não | **fica no Ritual**: ajuste por jogo, ligado pelo próprio jogo, não estado da máquina |
| 32. Polkit do `system76-power` | AN:`scripts/50-system76-power.rules` | Libera `com.system76.powerdaemon.*` sem senha para o grupo `sudo`. O applet do Meow cita esta regra (`src/energia.rs:55`); a policy instalada só declara `set-charge-thresholds` (`auth_admin`) | Desktop e portátil (no nitro-5 não deu para ler o `rules.d` sem root) | Não | **MeowSystem genérico** se a medida provar que o applet precisa dela para trocar o perfil; senão **apagar**. Medir antes do bloco 3 |
| 33. Ritual antigo | SB:`scripts/ritual-da-aurora.sh`, `ritual-da-aurora-user.sh`, `ritual-aurora-root.service`; AN:`scripts/ritual-da-aurora.sh` | `system76-power profile performance` e `GpuPowerMizerMode=1` | SB: nenhum (o cabeçalho diz DEPRECATED desde 29/04; a unidade está `disabled` no nitro-5; a `MATRIZ.md` a marca obsoleta). AN: debug manual | Não | SB: **apagar** (prova: DEPRECATED, `disabled`, MATRIZ). AN: segue a D1 |
| 34. Leituras de shell | SB:`functions/termico.zsh` `temp`; AN:`scripts/nitro/nitro-status`, `overclock-healthcheck.sh` | Mostram temperatura, ventoinha, perfil e limites | Cada um no seu PC | Em parte: o applet mostra o `estado` | **fica no Ritual** (leitura de terminal; não escrevem) |
| 35. Fora de energia que o grep pegou | SB:`aurora/99-aurora.conf`, `earlyoom`; AN:`maquinas/*/99-meow.conf`, `aurora-steam-slice.conf`, `aurora-game-watch*`, a `ExecCondition` do SH que pula o ciclo na bateria | Memória, cgroup, telemetria de jogo e a agenda do próprio Ritual | — | — | **fica no Ritual**: não é energia |

## (a) Dependências entre itens

1. O **perfil da plataforma** (13) depende do `predator_v4=1` (14) nos Acer; sem ele o arquivo não existe e o item se
   cala sozinho.
2. O **perfil por tomada** (9) puxa o 10, 11, 12, 13 e 15: um só dono decide o conjunto, ou o watchdog de um desfaz o
   do outro (foi a «guerra de escrita» que o `aurora-switcher` resolveu com o `/run/aurora/target`).
3. O **governor** (10) e o **switcher** (17) se excluem: sob governor `performance` o `amd-pstate` trava o EPP.
   Migrar o 10 sem decidir o 17 quebra o modo COOL.
4. O **gatilho de boot** (3) tem que existir antes de sair qualquer coisa do 1, 4, 5, 6 (o `modprobe.d`) e 16, porque
   hoje quem aplica no boot é o Ritual.
5. A **trava do Acer** (6) depende do DKMS instalado; o Meow só a religa. O **gatilho da tomada** (8) e o 9 andam
   juntos.
6. A **ventoinha** (19, 20) é independente do Meow, mas o 13 muda a curva da ventoinha do EC no Acer: com NBFC ligado,
   quem manda na ventoinha do nitro-5 é o NBFC, e o perfil vale só pelo limite de potência.
7. O **periférico sempre ligado** (22) e o cmdline (24) dividem dono com o Hefesto; qualquer passo ali pede medir
   antes quem escreve cada linha (regra da FRONTEIRA: «primeiro mede se o outro dono disputa»).

## (b) O que conflita com uma regra do MeowSystem e precisa de quem usa

**D1. Perfil de desempenho pela tomada (itens 9–13, 15, 33-AN).** Conflito: o applet troca o perfil e o Ritual o
desfaz (achado 3); o gosto muda por PC (nitro-5 quer `battery` na bateria, o portátil `balanced`; persistência da
NVIDIA ligada em dois e desligada no desktop). A GSD pede idempotente e com chave.
- (1) O Meow assume com chaves `ENERGIA_PERFIL_TOMADA` (`desempenho` padrão), `ENERGIA_PERFIL_BATERIA` (`equilibrado`
  padrão) e `ENERGIA_GPU_PERSISTENTE`; aplica na troca da tomada e no boot; a escolha no applet vale até a próxima
  troca da tomada. **Recomendado**: resolve a briga com um dono só e serve qualquer PC.
- (2) O Meow assume só a destrava (12) e o mapa `system76-power` → `platform_profile` (13); a política da tomada
  fica no Ritual de cada PC.
- (3) Nada migra; o Ritual para de tratar a escolha do applet como desvio.

**D2. `acer_wmi predator_v4=1` (item 14).** Conflito: é escrever em `/etc/modprobe.d` uma opção forçada de módulo,
que só vale no próximo boot; a GSD pede gesto para o que é de fora e não pode mandar digitar.
- (1) O Meow oferece um botão (pendência acionável) «Liberar o perfil da placa» só onde o `acer_wmi` está carregado
  com `predator_v4=N`, e o verbo da ponte escreve a linha. **Recomendado**.
- (2) O Meow escreve sozinho em todo Acer com `acer_wmi`.
- (3) Fica no Ritual de cada PC (como hoje).

**D3. `acer-wmi-battery` por DKMS (item 6).** Conflito: a decisão 72 diz que o Meow nunca instala módulo; sem o
módulo, um Acer novo fica `sem-suporte`.
- (1) Botão de pendência «Instalar a trava da bateria» só em Acer sem `charge_control_end_threshold`, com o commit
  pinado (9f90d75) dentro do Meow, rodado pela ponte quando quem usa clica. **Recomendado**: é «baixar pinado de
  repositório público», que a FRONTEIRA aceita como «faz», e continua sendo gesto.
- (2) O Meow só diz `sem-suporte` e a frase da decisão; quem instala é o Ritual de cada PC.
- (3) Nada muda; os dois Acer da casa já o têm.
Junto: versionar ou apagar a pasta `acer-wmi-battery/` fora do git no Spellbook (é do André).

**D4. «Sempre ligado» no desktop e o cmdline (itens 22, 24).** Conflito: custam bateria em notebook (o portátil os
tirou por isso), curam defeitos de um PC, e o Hefesto escreve parte das mesmas linhas; o `kernelstub` mexe no boot.
- (1) Ficam no Ritual de cada PC; o Meow não toca. **Recomendado**: são cura de defeito de hardware, não política,
  e um terceiro dono criaria disputa.
- (2) O Meow assume só onde não há bateria, com a chave `ENERGIA_PERIFERICOS`, e sem o cmdline.
- (3) O Meow assume tudo, cmdline inclusive.

**D5. Modo COOL e o `aurora-switcher` (item 17).** Conflito: um temporizador a cada 10 s escrevendo no sysfs, ligado
por sentinela volátil; idempotente, mas é gosto de um PC.
- (1) Vira o perfil «Equilibrado» do applet (governor `powersave` + EPP `balance_performance`, que o firmware já
  escala por carga) e o switcher sai. **Recomendado**: mesmo efeito com menos peça; medir antes com o `stress-ng`
  de 120 s do ESTADO de 08/12.
- (2) Fica no Spellbook como está (hoje inativo, sem sentinela).
- (3) O Meow porta o switcher inteiro.

**D6. Ventoinhas (itens 19, 20).** Conflito: escrever no EC ou forçar ID de chip é risco de hardware; a curva é gosto.
- (1) Ficam no Ritual de cada PC; o Meow só mostra o RPM no `estado` quando houver `fan*_input`. **Recomendado**.
- (2) O Meow oferece um botão «Ventoinha no máximo» onde existe `pwm*` gravável (genérico), sem NBFC nem `force_id`.
- (3) Nada no Meow.

## (c) Ordem de migração, em blocos pequenos

1. **Gatilho de boot do Meow** (item 3). Unidade de sistema `meowsystem-energia.service` (oneshot, depois do
   NetworkManager) e a regra 49 também no `add`; teste que prova que o boot aplica e que a 2ª passada é vazia. No mesmo
   bloco, nos dois zsh: o RA §13, o WD e o SH passam a chamar `/usr/local/lib/meowsystem/energia.sh aplicar` quando ele
   existe (e o `aurora-energia` só quando não existe). Prova nos três PCs.
2. **Saída do duplicado** (itens 1, 2, 4, 5, 7, 16, 23 e a parte do SB do 33). Bastão (§d), depois apagar. Só depende
   do bloco 1 no ar.
3. **Perfil pela tomada** (D1: itens 9–13, 15, 8, 32), se a D1 for (1). Uma etapa de `energia.sh` por vez: destrava (12)
   primeiro, que não tem escolha; depois perfil e `platform_profile` com leitura de volta; depois persistência. O
   applet deixa de ser desfeito. Medir no portátil (`nitro-profiled` sai) e no nitro-5 (RA §1–§3, §8, §11 saem).
4. **Gestos** (D2, D3): os dois botões de pendência e os verbos da ponte.
5. **Limpeza** (itens 18, 21) e a decisão D5, com a medida de 120 s.
O que fica no Ritual (D4, D6, itens 25–31, 34, 35) não entra em bloco.

## (d) O que remover de cada zsh, sem janela

A regra do bastão: **o Ritual só apaga o seu depois de o Meow ter passado e confirmado, na mesma passada.** O Ritual
roda como root; ao remover um arquivo seu, roda em seguida o `energia.sh aplicar` do Meow e relê o `estado`. Se o
Meow não está instalado, não remove nada. O `scripts/vizinhos.sh` do Meow já faz isso para o Andromeda: uma linha
`item … bloco` no `dados/contratos/vizinhos.tsv`, com a prova do lado do Meow, comenta o bloco com
`#vizinhos:<id>#`. Atenção: o RA e o WD rodam da cópia em `/usr/local/sbin`; comentar a fonte só vale depois do
`aurora-bootstrap.sh` (o self-heal do AN se reinstala sozinho a cada hora).

**Spellbook (`~/.config/zsh`, do André)**, depois do bloco 1:
- `aurora/aurora-energia`, `aurora/sudoers-aurora-energia`, `aurora/tests/energia.sh`, as linhas 239–248 do
  `aurora-bootstrap.sh`; no sistema, `/usr/local/bin/aurora-energia` e `/etc/sudoers.d/49-aurora-energia`.
- RA §13 e o bloco 3.4 do WD (trocados pela chamada do Meow no bloco 1, e depois apagados).
- `99-aurora-ultra-wifi.conf`, RA §9b e §10, as linhas 320–344 do `aurora-bootstrap.sh`, as checagens do WD e as
  linhas 83–87 do `aurora-self-heal.zsh`. Bastão: apagar `/etc/NetworkManager/conf.d/99-aurora-ultra-wifi.conf`,
  rodar o `energia.sh aplicar`, conferir `wifi.powersave=2` efetivo.
- Linhas 114–120 e 236–240 do `aurora-self-heal.zsh`.
- `scripts/ritual-da-aurora.sh`, `ritual-da-aurora-user.sh`, `ritual-aurora-root.service` e as citações no
  `install.sh` e no `aurora-bootstrap.sh` (a MATRIZ manda limpar as referências antes).
- Depois do bloco 3: RA §1–§3, §8, §9, §11, o modo bateria, as checagens equivalentes do WD, a
  `99-aurora-bateria.rules` (fonte e `/etc/udev/rules.d`). Depois do bloco 5: RA §12, `thermald` do
  `aurora-thermal-apply.sh` §6, e o que a D5 decidir.
- Antes de tudo: as edições sem commit do RA, do WD e do bootstrap (modo bateria) e as pastas fora do git são do
  André; ele decide se entram em commit antes de saírem.

**Andromeda (`~/Espelhos/zsh-andromeda`, da Vitória; o espelho é só leitura, a mudança vai pelo repositório dela)**,
depois do bloco 1:
- `scripts/aurora-energia`, `scripts/49-aurora-energia`, `tests/energia.sh`, o `_step_energia` do `install.sh`, o
  bloco v3.99 do SH; no sistema, os mesmos dois arquivos de `/usr/local/bin` e `/etc/sudoers.d`.
- `scripts/zz-aurora-wifi-powersave.conf` e o bloco v3.98. Bastão obrigatório: o `default-wifi-powersave-on.conf`
  está nos dois PCs dela, e sem este arquivo o efetivo cai para 3 até o Meow passar.
- A metade `nvidia-powerd` do laço `_nitro_unit` (portátil).
- `scripts/99-usb-power-change.rules` (morta desde 23/06).
- Depois do bloco 3: `scripts/nitro/nitro-profiled{,.service}`, a metade `nitro-profiled` do laço, o
  `10-nitro-persistence.conf` (se a D1 levar a persistência), o passo 1 do `ritual-aurora-root.service`, o
  `50-system76-power.rules` (se a medida do item 32 o der ao Meow), e o que o `nitro/nitro-setup.sh` confere disso.
- O `acer-nitro.conf` só sai se a D2 for (1) e o Meow já tiver escrito a linha dele.

## Fora deste inventário (uma linha cada)

- O Hefesto (`hefesto-dualsense4unix`) é um terceiro dono de energia (achado 5); o inventário dele é outro bloco.
- O `aurora-gpu-compositor` do SB escreve o modo gráfico do `system76-power` e o `COSMIC_RENDER_DEVICE`, que o Meow
  também escreve (verbo `gpu-compositor`): não é energia, mas é dono duplo.
- A `99-usb-kill-autosuspend.rules` do nitro-5 (09/04) não tem fonte no Spellbook: resto de uma cópia do Andromeda.
