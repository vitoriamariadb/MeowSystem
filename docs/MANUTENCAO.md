# Manutenção: o que acontece sozinho depois de cada atualização

O MeowSystem mantém três builds próprios: o compositor (`cosmic-comp` com a série de `dados/patches/`), o
menu de papel de parede da área de trabalho (`cosmic-files`) e o portal de captura de tela
(`xdg-desktop-portal-cosmic`, com a série `graficos` de `dados/patches/`). Cada build vale para uma versão do
pacote. Quando o apt troca a versão, o build é refeito sozinho, sem sudo e sem pergunta.

## O que roda sozinho

| quando | o quê | unidade |
|---|---|---|
| todo dia às 5h (ou no boot seguinte) | `meow doctor --consertar`; o build que faltar entra em segundo plano | `meow-doctor.timer` |
| por volta do meio-dia | a sentinela lê `apt list --upgradable` e, com `cosmic-*` novo, mede o candidato com `meow cosmic prever`; o resultado fica em `sentinela.tsv` | `meow-sentinela.timer` |
| depois de todo apt | o pós-apt refaz o que o COSMIC novo desfez (oráculo do tema, builds, doctor); a sentinela relê a fila | `meow-pos-apt.path`, `meow-sentinela.path` |
| todo apt, como root | o lançador remarca os `.desktop` que o pacote reescreveu | `/etc/apt/apt.conf.d/99-meow-lancador` |
| uma vez por login | o build que falta para a versão instalada | `meow-builds-login.service` |
| a cada minuto | o modo de leitura no degrau da hora | `meow-leitura.timer` |
| a cada 5 minutos | o mascote da hora | `meow-gato.timer` |
| 3 min depois do boot, e a cada 15 | o carrossel de papéis de parede volta se foi resetado | `meow-wallpaper.timer` |
| todo dia às 5h, dentro do doctor | o `cosmic-bg` que segura mais de 16 blocos ou 512 MB (RAM e troca) é encerrado e o `cosmic-session` abre outro; nunca com jogo aberto, no máximo uma vez por dia; a medida fica no `meow.log` | `meow-doctor.timer` |
| quando o painel do COSMIC cai | repõe o painel | `meow-painel.service` |
| quando um arquivo vigiado muda | acervo de mascote, papel apagado, fundo resetado, raio da barra, tema do Qt, bandeja do flatpak, jogos da Steam e do Heroic, derivados do pack | `meow-*.path` |

`AUTO_REPARO="nao"` no `meow.conf` desliga o doctor das 5h, a sentinela, o pós-apt e o build do login.

Pendência não aparece na tela (decisão 27): a queda do build, o COSMIC da fila que não recebe a série e o patch
que precisa de rebase ficam no log e no `meow doctor`.

## A cadeia de atualização

Os passos abaixo são os da cadeia de manutenção completa, a que roda na máquina de origem:
`sudo apt update && sudo apt full-upgrade && topgrade && sudo apt autoremove && cargo update && sudo apt autoclean && limpar_cache`.
O `limpar_cache` é uma função do shell daquela máquina, e não do MeowSystem; a linha dele vale
para qualquer limpeza do `~/.cache`.

| Passo | O que o MeowSystem faz |
|---|---|
| `apt update` | Nada. Nenhuma versão mudou, e nenhum byte é escrito. |
| `apt full-upgrade` | O hook de apt toca o carimbo, e o `meow-pos-apt` acorda. O menu é compilado primeiro (minutos), depois o compositor (~4 min com as dependências já baixadas, até meia hora do zero, com prioridade mínima) e o portal (minutos). |
| `topgrade` | Nada, se não trouxer COSMIC novo. Se trouxer, vale o passo de cima. |
| `apt autoremove`, `apt autoclean`, `apt clean` | Nada. O fonte baixado fica guardado em `~/.local/share/meowsystem/fontes/`, fora do cache do apt. |
| `cargo update` | Não é do MeowSystem. Fora de uma pasta de projeto ele sai com o código 101, e um `&&` depois dele interrompe o resto da cadeia. |
| `limpar_cache` | O `~/.cache` some, e os builds continuam. A árvore de compilação se refaz do fonte guardado no próximo build. |

## Os três gatilhos

Os três chamam a mesma função, `scripts/garantir_builds.sh`. Ela compila só o que falta para a versão
instalada. Uma segunda passada não escreve nada.

1. **Depois de todo apt**: `meow-pos-apt.path`, que vigia o carimbo do hook.
2. **Uma vez por login**: `meow-builds-login.service`. Ele pega o apt feito com a sessão fechada ou
   pelo TTY, quando nenhum vigia de usuário está de pé.
3. **No doctor**: às 5h e no «Consertar» do painel. O build roda em segundo plano, e a linha
   `patches` do doctor mostra «construindo».

Uma passada por vez: se o apt chega no meio do build do login, ele espera e confere de novo.

## Antes do apt

`meow cosmic prever` lê o COSMIC que está na fila do apt, sem instalar nada, e diz se a série de
patches e o esquema de chaves vão entrar na versão nova. O build pergunta ao fonte do
`cosmic-comp` qual receita ele traz: `just build-vendored` (do 4d14528 em diante), `make VENDOR=1`
(os fontes de antes) ou, sem nenhuma das duas, o `cargo build --frozen --offline` direto.

## O que só vale no próximo login

- **O compositor.** A sessão aberta segura o binário antigo. O build novo entra no próximo login,
  pelo shim em `~/.local/bin/cosmic-comp`. No doctor, a linha diz «build pronto, vale no próximo login».
- **O menu da área de trabalho.** Janelas novas do gerenciador de arquivos já trazem o menu novo. A
  área de trabalho só o mostra no próximo login.

O portal não espera o login: ele reinicia assim que o build fica pronto, e nunca com
compartilhamento no ar. Nesse caso a troca espera o compartilhamento acabar.

## Quando um build não sai

- **Patch obrigatório que não entra na versão nova.** Nada é trocado, e a sessão sobe com o
  compositor de fábrica. A versão espera um rebase do patch, num commit. Até lá nenhum gatilho
  tenta de novo; quando o commit chega em `dados/patches/`, o próximo gatilho compila a mesma versão.
- **Erro de rede ou de compilação.** O próximo gatilho tenta de novo. O registro do compositor fica em
  `~/.cache/meowsystem/cosmic-comp/compilar-<versão>.log`.
- **Build que cai duas vezes seguidas ao subir a sessão.** A guarda do shim o põe de lado, e a
  sessão volta ao compositor de fábrica até a próxima versão.
- **Portal: patch que não entra ou build que cai repetido.** O shim sobe o portal do pacote, e o
  compositor e o login seguem sem mudança. A recusa espera um rebase em `dados/patches/graficos.series`.
  A série sai do trilho quando `dados/patches/graficos.versao` declara `fim <versão>`, a primeira que traz a
  correção oficial. O registro do portal fica em `~/.cache/meowsystem/graficos/compilar-<versão>.log`.

## O espaço em disco

`dados/contratos/espaco.tsv` é o inventário: uma linha por caminho que o MeowSystem escreve, com nove
campos separados por tabulação: id, categoria, caminho (com `$MEOW_ESTADO`, `$MEOW_CACHE`, `$HOME` e
`$MEOW_RAIZ`, alternativas separadas por `|`), nome curto, minutos para refazer, teto em MB, corte,
o que o desinstalar faz (`sim`, `nao`, `passo` ou `backups`) e a dica da tela. A categoria é
`reconstruível`, `backup` ou `de quem usa`. O corte é `unidades` (artefatos do cargo por idade e por
teto), `versoes:N` (o cache do build em uso e dos mais novos), `guardados:N` (o que já está pronto ou baixado, por versão do pacote), `recentes:N` (as N revisões usadas por último, sem versão de pacote para comparar), `ocioso` (parada há dias e, com teto, o mais antigo sai primeiro), `orfao`, `rotacao:dias:quantas` ou `nunca`.
`tests/espaco.sh` cobra que todo caminho que o código escreve tenha dono nesse arquivo.

- **No fim de cada build** de applet, o que não serve ao build atual sai do `.target`; o fim do build do
  compositor e do menu do Arquivos passa pelos mesmos tetos, sem esperar o doctor.
- **No doctor**, a linha `disco` mede o Meow; acima do teto o conserto corta, e com o disco em 85% ou mais os
  tetos caem pela metade.
- **Nunca** se corta o que é de quem usa, o build em uso, nem durante um build (a `builds.lock` e a trava
  `.cargo-lock` do cargo). Quem corta segura a `builds.lock` do primeiro corte ao último; o build que já a
  segura entrega o fd em `ESPACO_TRAVA_FD`.
- **`meow espaco`** mostra o peso por categoria; **`meow espaco liberar`** (o botão Liberar da aba Espaço,
  em Extensões) tira tudo o que se reconstrói, e o próximo build compila de novo.
- **Desinstalar** apaga o estado, o cache, os builds e os backups e diz quanto liberou. Os temas, as
  imagens e as listas que você montou ficam; `./install.sh --uninstall --guardar-backups` guarda os backups.

## Como voltar

| para voltar | faça |
|---|---|
| o tema do COSMIC de antes do MeowSystem | `meow desfazer` |
| o MeowSystem inteiro fora da máquina | `./install.sh --uninstall` |
| o compositor de fábrica no próximo login | **Remover** no cartão do Compositor (Extensões, aba Builds), ou `meow compositor desativar`: tira o shim e grava `COMPOSITOR="nao"`; **Instalar**, ou `meow compositor ativar`, religa |
| o menu de fábrica do `cosmic-files` | `FILES_MENU="nao"` no `meow.conf` |
| o portal e a policy do Chrome de fábrica | **Remover** no cartão Aprimoramentos gráficos, ou `meow graficos reverter`: tira o shim, o drop-in e a policy e grava `GRAFICOS="nao"` |
| sem ponte root | `PONTE_ROOT="nao"` no `meow.conf` |
| outro pack | **Aplicar tema** na porta Tema, ou `meow pack usar <id>` |
| um pack importado fora | `meow pack remover <id>` |
| um ajuste ao valor de fábrica | **Restaurar**, no cartão dele |

Os builds ficam guardados, sem efeito, depois de removidos.

## Os ganchos de quem desenvolve

`meow ganchos instalar` põe o `pre-commit` (a higiene) na pasta comum do git e grava as chaves `ganchos.pre-push` e
`ganchos.post-merge` no clone; o `pre-push` recusa push para o `master` de ponta sem assinatura. `meow ganchos conferir`
diz o que falta (sai 1 se falta algum) e `meow ganchos remover` devolve o `pre-commit` de antes e apaga as chaves. Os
três chamam `scripts/ganchos.sh` no clone que o `meow` acha. O `install.sh` não instala gancho e o `meow doctor` não o
cobra: é gesto de quem desenvolve, nunca de quem só usa.
