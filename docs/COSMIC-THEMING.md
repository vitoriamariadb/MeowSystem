# Como o COSMIC se veste: o que foi medido

Fatos medidos na máquina de origem (Pop!_OS 24.04, COSMIC 1.0.12 em 08/2026), com o jeito de medir.
Quem escreve cada chave está em [`FRONTEIRA.md`](FRONTEIRA.md); o que acontece depois do apt, em
[`MANUTENCAO.md`](MANUTENCAO.md).

## 1. Não existe CLI de tema, e o daemon não deriva

O tema que o sistema lê (`CosmicTheme.Dark/v1` e `/v2`) é derivado do que a GUI edita
(`CosmicTheme.Dark.Builder/v1`). Quem deriva é o app `cosmic-settings`, com a janela aberta: escrever
o `accent` no Builder não mudou o `Dark/v1`, com o `cosmic-settings-daemon` vivo.

- Um tema novo é importado pela GUI uma vez; `scripts/capturar_tema.sh` fotografa o resultado e
  `scripts/aplicar_tema.sh` o reproduz por cópia.
- Não se escreve chave por chave nas árvores derivadas: `v1` e `v2` discordam entre si (30 e 38
  chaves), e o resultado é um tema híbrido.
- `sudo` perto de `~/.config` não: um arquivo de dono root ali faz a GUI de tema falhar em silêncio.

## 2. O nome do tema é o laço externo; `hicolor` é o fim da fila

Na busca de ícone, o laço de fora é o nome do tema e o de dentro é o diretório-base. Ordem vista
por `strace` (num `Xvfb`), com o tema `MeowTesteIcones` selecionado:

```
1. /usr/share/icons/MeowTesteIcones
2. ~/.local/share/icons/MeowTesteIcones
3. /usr/share/icons/breeze-dark              <- Inherits
4. /usr/share/icons/Cosmic
5. ~/.local/share/flatpak/exports/share/icons/hicolor
```

- `~/.local/share/icons/<tema selecionado>` vence `/usr/share/icons/hicolor`: o MeowSystem entrega
  os ícones em `~/.local/share/icons/MeowSystem-Icons`, sem nada em `/usr/share`.
- `/usr/share` só vence `~/.local/share` quando o nome do tema é o mesmo nos dois.
- Dentro de um tema, todo `.svg` é tentado antes de qualquer `.png`: basta `scalable/apps/*.svg`.
- A crate `cosmic-freedesktop-icons` lê `[Icon Theme]`, `Inherits` e `Directories`; ignora `Type`,
  `MinSize`, `MaxSize`, `Threshold` e o `icon-theme.cache`.
- `cosmic-panel` e `cosmic-app-list` leem a config no início da sessão: trocar ícone pede reiniciar
  o painel.
- O `index.theme` do `hicolor` do usuário não declara `scalable/apps`: SVG solto ali é ignorado.

## 2b. Claro e escuro são um tema só, com um interruptor

O COSMIC guarda duas árvores independentes, `CosmicTheme.Dark` e `CosmicTheme.Light`, e
`CosmicTheme.Mode/v1/is_dark` diz qual vale. Toda captura traz as duas árvores no tema do pack, e
`MODO=auto` só escreve o `is_dark` conforme o horário, sem reaplicar árvore.

## 3. O mascote do painel

O mascote que se vê é o botão do dock, `com.system76.CosmicPanelAppButton`, que vem do tema de
ícones e é resolvido no arranque do `cosmic-panel-button`:

| o que se faz | o que acontece |
|---|---|
| reescrever o SVG do botão no tema de ícones | nada muda |
| matar o `cosmic-panel-button` | buraco no dock: o `cosmic-panel` não ressuscita applet morto |
| `meow painel reciclar` | o botão volta em cerca de 6 s com o mascote novo |

O `cosmic-files-applet`, que desenha a área de trabalho, é filho do `cosmic-session`: reciclar o
painel não o toca, e matá-lo funciona.

O applet `dev.cappsy.CosmicExtAppletLogoMenu` (fora da barra nesta casa) guarda o caminho em
`custom_logo_path`: trocar a chave troca a logo na hora, reescrever o arquivo apontado não, e um
nome terminado em `-symbolic.svg` é achatado numa cor só.

## 4. Onde cada cor mora, e em que formato

| caminho | formato | exemplo |
|---|---|---|
| `CosmicTheme.Dark/v1/background` | floats sRGB, sem gama | `base: ( red: 0.19223961, ... )` |
| `CosmicTheme.Dark/v2/background` | texto hex | `base: "#313250D9"` |

`CosmicTheme.Dark.Builder/v2` não tem chave de cor: todas vivem em `Builder/v1`.

## 4h. As duas árvores estão vivas

A `v2` é lida pelo `cosmic-panel` e pelos programas nativos; a `v1`, pelos applets flatpak de
`libcosmic` antiga (Discos, Área de transferência). A GUI não deriva mais a `v1`.

Mede-se sem tocar na sessão: todo cliente de `cosmic-config` põe uma watch de inotify no diretório
que lê, e o bind-mount do flatpak preserva o inode.

```
for f in /proc/<pid>/fdinfo/*; do grep -H ^inotify "$f"; done   # ino: em hex
stat -c '%i %n' ~/.config/cosmic/com.system76.CosmicTheme.*/v*  # inode em decimal
```

A `v1` é gerada, nunca escrita à mão: `scripts/gerar_tema_v1.py` pega o arquivo `v1` que o próprio
COSMIC escreveu (`packs/meowsystem/temas/capturados/original/`) e troca só os números de R, G e B
pelo valor do mesmo caminho na `v2` da captura. O alpha não entra, porque é de quem usa (os
controles de vidro): o popup desses applets fica opaco.

## 4g. Ícone `symbolic`: a cor do arquivo é jogada fora

O toolkit repinta o `symbolic` inteiro com a cor de texto do tema e preserva só o alpha, em SVG e em
PNG. Não existe ícone colorido na barra nem nas páginas das Configurações; o que se muda ali é o
desenho. Ícone de aplicativo não passa por esse caminho.

- Os nomes dos 126 ícones que o COSMIC pede saem por dicionário: as strings do Rust ficam coladas no
  binário, então se casa `strings -a` de `cosmic-settings`, `cosmic-applets`, `cosmic-osd` e
  `cosmic-notifications` contra os nomes `*-symbolic.svg` que existem em disco, o mais longo primeiro.
- O SVG do Arcticons vem sem `stroke-width` num `viewBox` de 48: a 22 px o traço de 1 some. Dobrar o
  `stroke-width` resolve; o atributo duplicado é XML inválido e o SVG inteiro é recusado calado.
