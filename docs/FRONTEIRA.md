# Fronteira: quem escreve o quê

Duas máquinas de manutenção podem rodar no mesmo computador. O **MeowSystem** cuida da
**aparência**: tema, ícones, papel de parede, mascote, vidro, painel, lançador. Um vizinho como o
**Ritual da Aurora** (`~/.config/zsh`, self-heal como root) cuida do **sistema**: pacotes, energia,
atalhos, wrappers em `/usr/local/bin`. O MeowSystem não depende de vizinho nenhum; numa máquina sem
ele, as linhas «Aurora» da tabela não têm outro dono além do COSMIC.

## A regra

- **Onde os dois querem mandar no mesmo arquivo, o visual é do MeowSystem.** Onde um hook (git ou
  apt) ou o Andromeda disputam com o MeowSystem, vence o MeowSystem.
- **Vencer é poder escrever a linha, com as quatro guardas**: uma linha e nunca o arquivo inteiro,
  backup antes (backup que falha aborta a escrita), em voz alta na saída, e uma chave no
  `meow.conf` para desligar.
- **Primeiro mede se o outro dono disputa a linha.** Sem disputa, nada muda.
- **Em código:** a TRAVA 1 do `scripts/lib/comum.sh`. O `meow_escrever` recusa `/usr/share`,
  `/usr/local/share`, `/usr/bin` e `/usr/lib`, e os caminhos que `~/.config/meow/vizinhos.conf`
  declara de outro projeto. Uma linha `!caminho` é a exceção por arquivo: o `.zshrc` do ZDOTDIR
  recebe o bloco marcado do terminal (decisão 20), e o `scripts/terminal_bloco.sh` escreve essa
  linha.
- **O vizinho confere, não conserta.** O self-heal roda `meow doctor` (só lê) e imprime uma linha
  de resumo; o `--consertar` decide sobre gosto e não cabe num self-heal de hora em hora.
- **O MeowSystem desliga no vizinho o que já faz**, só pelo `scripts/vizinhos.sh`, só nas linhas
  marcadas do `dados/contratos/vizinhos.tsv` e com cópia de antes. É a única escrita dele na
  árvore de outro projeto, e `VIZINHOS_DESATIVAR="nao"` no `meow.conf` a desliga.

A outra fronteira, de dentro do repositório, mora em [`PACKS.md`](PACKS.md#a-fronteira-dados-contra-packs):
`dados/` é o que o MeowSystem é, `packs/` é o que ele veste, `~/.local/state/meowsystem/` é o que
a máquina gerou.

## A tabela

| alvo | dono |
|---|---|
| `~/.config/cosmic/com.system76.CosmicTheme.*`, incluindo `frosted_maximized_apps` | **Meow** |
| alpha do `base:` de `background`/`primary`/`secondary` (`vidro_janela.py`), só onde falta a chave nativa | **Meow** |
| `CosmicPanel.{Panel,Dock}/v1/keep_style_on_maximize` | **Meow** (a GUI não tem controle) |
| `CosmicPanel.{Panel,Dock}/v1/opacity` | **quem usa**, pela GUI |
| escala das saídas | **quem usa**; o `install.sh` aplica `ESCALA_TELA` só quando pedido |
| `CosmicPanel.*/v1/plugins_{wings,center}` | **quem usa**; o `extensoes_build.sh` só avisa quando falta a linha |
| ciclo de vida do `cosmic-panel` e o painel vivo que não desenha (`scripts/lib/painel.sh`) | **Meow** (`meow-painel.service`) |
| `CosmicTk/v1/icon_theme`, `icon_theme` e `mono_font` das quatro casas `CosmicTheme.{Dark,Light}{,.Builder}` (onde a libcosmic nova os lê), `~/.local/share/icons/MeowSystem-Icons`, `hicolor/index.theme` | **Meow** |
| `font` das quatro casas do tema | **quem usa** (o Configurações grava a escolha ali); o `instalar_fontes.sh` só semeia com a `interface_font` do Tk onde falta |
| `/usr/share/icons/hicolor/.../CosmicAppLibrary.svg`, `~/.config/cosmic/logos/` | **Meow** |
| `~/.local/share/applications/` (lançador, sombras dos applets da casa, uma por extensão) | **Meow**; `NoDisplay`, nunca `Hidden=true`, para não matar o handler de MIME |
| `/usr/share/applications/*` (`NoDisplay`, nome curto) | **Meow**, pela ponte root |
| `/usr/local/share/applications/{google-chrome,steam}.desktop` (wrappers de `Exec=`) | **Aurora** |
| `~/.local/bin/meowsystem-*`, `~/.local/state/meowsystem/extensoes/` | **Meow** |
| `~/.config/cosmic/io.github.meowsystem.NowPlaying/v1/*`, `~/.config/meowsystem/extensoes/*/tema.conf` | **Meow** |
| `album-color-enabled` do applet de mídia, `ultima_{temperatura,textura}` do applet de leitura | **quem usa** |
| `~/.local/state/cosmic/io.github.meowsystem.Soneca/v1/modo` (o modo Desperto ou Ronronar do applet Soneca) | **quem usa**; o Meow não lê nem escreve |
| `CosmicComp/v1/leitura_{temperatura,textura}` | **Meow** escreve o degrau da hora; **quem usa** escreve à mão pelo applet |
| `CosmicComp/v1/leitura_{agenda,hora_inicio,hora_fim}` | **quem usa**; o Meow lê e obedece |
| `pinned_workspaces` | **Meow** (`scripts/areas.sh`) |
| `CosmicComp/v1/workspaces` (só o `workspace_mode`; layout, digitação e volta ficam como estão) | **Meow** (`scripts/areas.sh`), com `AREAS_NOMES` preenchido |
| `~/.config/cosmic/com.system76.CosmicBackground` | **Meow** |
| ciclo de vida do `cosmic-bg` | **COSMIC** (`cosmic-session`); o Meow só o encerra acima do teto de memória (`scripts/papel_memoria.sh`), pelo PID conferido |
| `/var/lib/cosmic-greeter/.config/cosmic` | **Meow**, pela ponte root |
| `~/.config/cosmic/com.system76.CosmicSettings.Shortcuts`, `~/.config/autostart/`, `org.gnome.desktop.wm.preferences` | **Aurora** |
| `org.gnome.desktop.interface cursor-theme`, `~/.icons/default/index.theme` | **Meow** (`cursor.sh`); o `cosmic-comp` lê o segundo |
| `/usr/local/bin/*` | **Aurora** |
| `~/.local/share/zsh/site-functions/_meow` | **Meow**; a linha do `fpath` é do shell de quem usa |
| `~/.config/fastfetch/`, `~/.config/meowsystem/fzf.sh` | **Meow**; a linha que carrega o fzf é do shell de quem usa |
| tema do qBittorrent | **Aurora**; o `meow` chama o script de lá |
| `cosmic-comp` com a série de `dados/patches/` | **Meow, por PATH**: build em `~/.local/libexec/meow/cosmic-comp/<versão>/`, o shim `~/.local/bin/cosmic-comp` escolhe a cada sessão; `/usr/bin/cosmic-comp` é do apt e a tela de login usa só ele |
| `dados/patches/series` e `dados/patches/*.patch` | **Meow** |
| `cosmic-files` e `cosmic-files-applet` | **Meow, por PATH**; o build sai da frente quando o pacote sobe sem build correspondente |
| `xdg-desktop-portal-cosmic` com a série de `dados/patches/graficos.series` | **Meow, pelo drop-in**: o build mora em `~/.local/libexec/meow/graficos/<versão>/`, o `meow-graficos.conf` do `org.freedesktop.impl.portal.desktop.cosmic.service.d` aponta para o shim `portal-shim`, e o shim escolhe a cada subida entre o build e `/usr/libexec/xdg-desktop-portal-cosmic`, do apt. É do Meow, como o `cosmic-comp`, porque o defeito é do upstream (#286, #384), o conserto é patch, e a captura de tela é o outro lado do compositor que o Meow já mantém; sai do trilho quando `dados/patches/graficos.versao` declara a versão com a correção oficial |
| `/etc/opt/chrome/policies/managed/compartilhar-tela.json` | **Meow**, pela ponte root, só com o `google-chrome-stable` instalado. É do Meow porque faz parte da build do portal: o arquivo é igual em todo PC, e o `meow graficos reverter` o tira. O resto da pasta (os arquivos da Aurora, por exemplo) o Meow não toca |
| `/etc/apt/apt.conf.d/99-meow-lancador`, `/usr/local/sbin/meow-lancador-apt.sh` | **Meow** (o `sbin` separa do `/usr/local/bin` da Aurora) |
| `/etc/apt/apt.conf.d/99-ritual-aurora-self-heal` | **Aurora** |
| `/usr/local/lib/meowsystem/{ponte_root.sh,perfil}`, `/etc/sudoers.d/49-meowsystem-ponte` | **Meow**; o `sudoers.d` é compartilhado, cada projeto escreve só o seu arquivo |
| `/usr/local/lib/meowsystem/energia.sh`, `/etc/udev/rules.d/49-meowsystem-energia.rules`, `/run/meowsystem-energia-rearme` (a marca do último rearme da trava), `/etc/NetworkManager/conf.d/zz-meowsystem-wifi-powersave.conf` (seção própria `[connection.meowsystem-wifi-powersave]`; o `99-meowsystem-wifi.conf` de antes o `aplicar` remove), o limite de carga da bateria, o `nvidia-powerd`, a economia do Wi-Fi e o EEE do cabo | **Meow** (decisão 72), pela ponte root; sem disputa nada muda: o drop-in do NetworkManager só entra quando a configuração efetiva dele, lida pela precedência do `NetworkManager.conf(5)`, não vale `wifi.powersave=2`, e o que o `aurora-energia` da Aurora já mantém não se reescreve |
| `/etc/systemd/system/meowsystem-energia.{service,timer}` (o `aplicar` no boot, na volta da suspensão e de dez em dez minutos), `/etc/systemd/system/meowsystem-energia-vigia.service` (o `aplicar` na hora em que o `system76-power` emite `PowerProfileSwitch`, no máximo seis vezes por minuto), `/run/meowsystem-energia.lock` (uma passada do `aplicar` por vez), `/var/lib/meowsystem/energia-perfil` (a escolha do applet por fonte), o perfil do `system76-power`, o governor, o EPP, o boost, a velocidade máxima, o `platform_profile` e a persistência da NVIDIA | **Meow** (decisão 74), pela ponte root; o applet do Desempenho escolhe o perfil e o Meow o mantém |
| `/var/lib/nbfc/configs/* (Meow forte).json`, `* (Meow moderada).json` e `* (Meow silenciosa).json`, e o `SelectedConfigId` do `/etc/nbfc/nbfc.json` entre a config da máquina e as derivadas dela | **Meow** (decisão 75), pela ponte root; a config da máquina em `/usr/share/nbfc/configs` é do Ritual ou do pacote, e o Meow só a lê: o nome da derivada contém o dela, e o `aurora-thermal-apply` a reconhece como escolhida |
| `/etc/systemd/system/meowsystem-energia-turbo.service` (só onde a CPU está na tabela de exceção do `energia.sh`), `/run/meowsystem-energia-turbo` (o PID do laço), `/var/lib/meowsystem/energia-turbo` (o modo do perfil no ar) e o `scaling_max_freq` de cada núcleo enquanto o laço está de pé e o modo não é `sempre` | **Meow** (decisão 76), pela ponte root; ao parar, o laço devolve o máximo da CPU; o laço do turbo não escreve em ventoinha |
| `/var/lib/meowsystem/ventoinha-mapa` (o mapa provado dos canais), `/var/lib/meowsystem/ventoinha-curva` (a curva no ar), `/var/lib/meowsystem/ventoinha-recusa` (a curva recusada, e por quê), `/run/meowsystem-energia-ventoinha` (o PID do laço), `/run/meowsystem-ventoinha-provas` (o que o `meow ventoinhas criar` provou de cada canal, o valor a devolver de uma prova interrompida e a marca da prova de dez minutos; some no reboot), `/etc/systemd/system/meowsystem-energia-ventoinha.service` (só onde o mapa vale) e, enquanto o laço está de pé e a curva não é `original`, o `pwmN` e o `pwmN_enable` dos canais provados como ventoinha | **Meow** (decisão 77), pela ponte root; canal não provado e canal de bomba o Meow não escreve, fora os segundos da prova do `meow ventoinhas criar`, em que cada canal vai a um valor da faixa do meio e volta ao valor e ao modo de antes; ao parar, o laço devolve cada canal ao valor e ao modo do instantâneo; onde um vizinho fixa as ventoinhas no boot (o `aurora-fan-ultra` do Ritual), esse estado é o `original`: o Meow não desliga nada no vizinho e reescreve o canal provado que o vizinho sobrescrever com a curva no ar |
| `/etc/modprobe.d/meowsystem-acer-wmi.conf`, `/etc/modprobe.d/meowsystem-acer-wmi-battery.conf`, `/etc/modules-load.d/meowsystem-acer-wmi-battery.conf`, `/usr/src/acer-wmi-battery-0.1.9f90d75` (só em Acer) | **Meow** (decisão 73), pelo verbo `acer-instalar` da ponte; os arquivos de mesmo fim do Ritual (`acer_wmi-predator.conf`, `acer-nitro.conf`, `acer-wmi-battery.conf`) são dele e ficam como estão |

## O que é de quem usa

Usar o produto não vira commit.

| o quê | onde | quem escreve |
|---|---|---|
| as chaves (pack, flavor, destaque, modo, horários, o que esconder) | `~/.config/meow/meow.conf` | o painel, o `--wizard` ou à mão; o `meow.conf.exemplo` é o de fábrica |
| a escolha de ícone por programa | `~/.config/meow/icones-escolhidos.map`, `icones-traco.map`, `icones-convertidos.map` | o seletor e a oficina do painel |
| desenhos enviados e retoques | `~/.local/share/meowsystem/icones-enviados/`, `retoques/`, `convertidos-apps/` | o painel |
| os packs de quem usa | `~/.local/share/meowsystem/packs/<id>/` | `meow pack novo`, `meow pack importar` |
| os vizinhos (outros projetos que mandam em pedaços do home) | `~/.config/meow/vizinhos.conf`, modelo em `dados/contratos/vizinhos.conf.exemplo` | à mão; vazio é o normal |
| o que a máquina gerou (logs, matriz dos builds, sentinela, pendências) | `~/.local/state/meowsystem/` | o próprio MeowSystem |

O que é da conta, e não do projeto, só quem usa decide: o `NOPASSWD: ALL` do sudoers (decisão 43),
o dispositivo de render do compositor (decisão 6) e o askpass da sessão (decisão 5).

## A ponte root

| arquivo | modo | o que é |
|---|---|---|
| `/usr/local/lib/meowsystem/ponte_root.sh` | `0755 root:root` | um conjunto fechado de verbos, com os destinos dentro |
| `/usr/local/lib/meowsystem/perfil` | `0644 root:root` | `raiz`, `usuaria` e `lar`, escritos por root |
| `/etc/sudoers.d/49-meowsystem-ponte` | `0440 root:root` | libera só os verbos da ponte, sem senha |

- **Nenhum verbo aceita argumento.** Nome e conteúdo entram por stdin: um curinga no sudoers seria
  `NOPASSWD: ALL` com outro nome.
- **Os verbos:** `desktop` e `desktop-banco` (só `.desktop` que já existem), `greeter-ver` e
  `greeter-aplicar`, `apt-hook-instalar` e `apt-hook-remover`, `completion-instalar` e
  `completion-remover`, `flatpak-global-limpar` (só as chaves de tema que apontam para tema
  ausente), `libreoffice-remover` e `libreoffice-devolver`, `atualizar` e `limpar` (só os
  repositórios já configurados), `gpu-compositor` e `gpu-compositor-tirar` (só a linha
  `COSMIC_RENDER_DEVICE` do `/etc/environment`, com o arquivo de antes guardado), `chrome-policy` e `chrome-policy-tirar` (só o
  `compartilhar-tela.json`, com o texto de dentro da ponte, e só com o Chrome instalado), `pacotes` (só a lista literal de dentro da ponte; o
  `tests/doctor-veredito.sh` cobra que ela seja a do `etapa_pacotes`), `energia-aplicar` (só roda o `energia.sh` instalado, com o ambiente limpo), `ventoinha-provar`, `ventoinha-gravar`, `ventoinha-esquecer` e `ventoinha-ensaiar` (o assistente `meow ventoinhas criar`: o canal `pwm1` a `pwm9`, o rótulo de cada canal e a curva com os pontos entram por stdin, conferidos por lista, e quem escreve é o `energia.sh` instalado, com o ambiente limpo), `acer-instalar` (só em Acer, com a fonte e os sha256 de dentro da ponte) e `estado`, que só lê.
- **Cada uso vai para o journal:** `journalctl -t meowsystem-ponte`.
- **A ponte não se instala nem se atualiza.** Trocá-la pede a senha, no `install.sh`; por isso
  `ponte` fica sempre em `SEM_CONSERTO`. O `visudo -c` roda antes de o arquivo entrar.
- **Para tirar:** `PONTE_ROOT="nao"` no `meow.conf`. A passagem seguinte remove a ponte e a regra,
  e o sudo volta a ser pedido no terminal.

## O conserto

Uma etapa que sabe o conserto **faz**, ou oferece **um botão que faz**. Quando o que falta é
decisão humana, a mensagem diz **a decisão**, nunca a receita.

| saída | quando | exemplo |
|---|---|---|
| faz | o conserto é nosso e não tem escolha dentro | `fastfetch_logo.sh` apara a altura do mascote |
| botão | o conserto é nosso, a hora é de quem usa | `areas.sh alfinetar-primeira`, o tema do Spotify, o build do menu |
| a decisão | nenhum conserto deste projeto alcança | o binário do `spicetify`, o `qBittorrent.conf` |

Baixar de repositório público, pinado, é «faz». Em código: `meow_pendencia_acionavel <id>
"<frase>" "<comando>"` e `meow_pendencia_resolvida <id>`, no `scripts/lib/comum.sh`, escrevem
`$MEOW_ESTADO/pendencias.tsv`; o painel lê por `/api/pendencias` e desenha na porta Manter. O botão
só aparece quando a linha tem comando **e** o id está em `ACAO_DA_PENDENCIA`.

## O contrato das etapas

- **Estado declarado, com um dono só.** Nenhum hex em script: a cor vem da paleta, o destino vem de
  um mapa. Duas rotinas na mesma chave é defeito.
- **Backup antes de sobrescrever.** Falhar o backup aborta a escrita. A retenção é das 10 últimas
  passagens, e a poda é de quem vê a fila inteira (o runner, o `meow desfazer`).
- **Idempotência por conteúdo.** Idêntico ao que se ia escrever não se reescreve, e quem não
  escreveu diz que não escreveu.
- **Códigos de saída:** `0` certo, `1` divergente, `2` erro, `3` falta dependência. O 3 deixa o
  auto-reparo quieto quando o app não está instalado.
- **Falha por unidade.** Cada etapa retorna código e nenhuma chama `exit`; o `install.sh` não usa
  `set -e`.
- **Uma passagem por vez:** quem escreve pega `~/.local/state/meowsystem/lock`.
