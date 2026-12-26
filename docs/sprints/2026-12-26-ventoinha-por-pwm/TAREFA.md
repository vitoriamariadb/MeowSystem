# As ventoinhas seguem o perfil também pelo `pwm` do kernel, e cada pessoa desenha a curva da sua máquina

Estado em 26/12/2026, depois da leitura final: as três tarefas estão escritas, conferidas e commitadas no ramo
`ventoinha-por-pwm` (a partir do `master` `36a2d32`), sem push. Tudo foi provado num `/sys` de mentira, no
notebook; **nenhuma ventoinha de verdade foi tocada**. Falta integrar e fazer o aparelho. O que só depende dela
está numa página só: a seção «O que só depende dela: a página única». Os comandos de cada prova no aparelho estão
em «O que só se prova no aparelho, com ela».

A pesquisa inteira, com as fontes: `~/.config/zsh/docs/PESQUISA-2026-12-25-ventoinhas.md` (repositório Andromeda).
Este arquivo basta para trabalhar; a pesquisa é para quem quiser a origem de um número.

## A decisão (AskUserQuestion, 26/12)

Ela perguntou por que não há curva nos outros PCs e por que o MeowSystem não deixa cada pessoa criar a da própria
máquina. Entre os escopos, escolheu **«portátil e o assistente»**: os pontos da curva passam a ser de quem usa, o
`pwm` do kernel vira um segundo tipo de controle, e um assistente guiado prova os canais. Vira a decisão 77 (texto
proposto abaixo) e uma linha na `docs/FRONTEIRA.md`, no mesmo commit que o código que as lê.

## O que ela respondeu depois desta tarefa escrita (26/12, AskUserQuestion; vale sobre o resto do texto)

1. **Curva também no Desempenho.** Os três perfis ganham curva, com o mesmo piso de 40 %. Onde este texto disser
   que o Desempenho segue em 100 % fixo (`original`), vale esta resposta. O `original` continua existindo como
   escolha dela por perfil e como o que se devolve ao sair.
   **O NOME DA TERCEIRA CURVA É «forte», NÃO «firme»** (palavra dela, 26/12, depois de ler «firme»: «Troca firme
   por forte»). Vale em tudo: o valor da chave (`forte`), o nome da chave de pontos, o nome da derivada do NBFC
   («Meow forte»), mensagens, ajuda, exemplo, READMEs, página do painel, decisão e provas. Onde este arquivo ou o
   código já commitado disser «firme», leia e escreva «forte». **Quem confere a Tarefa 2: se a implementação
   fechou com «firme», a troca é sua, com prova de que não sobrou nenhuma ocorrência (`git grep -n -i firme`
   dentro do que o bloco tocou tem de voltar vazio, fora este parágrafo).**
   **A curva do Desempenho é uma terceira, só dele: a «firme»** (AskUserQuestion de 26/12, 01h30, depois da
   Tarefa 1 fechada). Sobe mais cedo e chega a 100 % antes da moderada; os pontos dela são editáveis como os das
   outras duas (mesma validação, mesmo piso, chave própria ao lado das duas que a Tarefa 1 criou, com as mesmas
   provas e a mesma entrada na página do painel e nos READMEs). O padrão passa a ser: Desempenho `firme`,
   Equilibrado `moderada`, Economia `silenciosa`; `original` continua sendo escolha por perfil. Os pontos de
   fábrica da `firme` são proposta de quem implementa, «a validar por ela», e têm de ficar acima dos da moderada
   em todo o trecho. **Quem implementa ou confere a Tarefa 2 e leu este arquivo antes desta resposta: a `firme`
   entra na Tarefa 2; se a implementação já fechou sem ela, o conferente a acrescenta.** No nitro-5 (NBFC) a
   `firme` vale igual: é mais uma derivada da config da máquina.
2. **Piso de 40 %** aceito. A 5 °C do limite, qualquer curva vai a 100 %.
3. **Teste no portátil autorizado**, com ele parado e na tomada. Quem roda é quem coordena (pede sudo), nunca um
   agente. A linha permanente no `modprobe.d` segue sendo pergunta para depois da prova.
4. **A bomba do desktop: ela não sabe.** Vai olhar com o PC desligado, com o guia
   `~/.config/zsh/hardware/meowsystem/pendencias/2026-12-26-cabo-da-bomba/index.html`. Até lá **nada escreve no
   `pwm1` (CPU_FAN) do desktop**: o código nasce com o desktop sem mapa provado, portanto sem curva.

### O que já se sabia do desktop e a pesquisa não tinha (guia do PC de 06/12/2026)

- **CPU_FAN:** recebe o cabo branco de 4 fios do water cooler, anotado na foto dela como «CPU_FAN (bomba)». O
  `fan1` a cerca de 2.300 RPM pode ser a rotação da **bomba**, não a da ventoinha do radiador. Não se sabe se a
  ventoinha do radiador divide esse conector.
- **SYS_FAN1:** recebe o cabo de **2 fios** (terra e PWM) do hub LED5W, que alimenta as ventoinhas do gabinete
  direto da fonte. Sem o fio do sensor, a placa nunca recebe a rotação: é por isso que o `fan2` lê 0 RPM com tudo
  girando. Está resolvido e aceito; não é hipótese a investigar.
- Consequência para o tipo `pwm`: um controle pode **não ter leitura de rotação** (o hub). A regra «rotação caiu
  a zero, volta ao original» não serve para ele; o piso, o teto por temperatura e a volta automática têm de
  funcionar sem `fan*_input`. O assistente tem de saber dizer «este controle não mostra a rotação» em vez de
  recusar ou de concluir que a ventoinha parou.

### Como este bloco roda (regra dela de 26/12)

Ela está usando o desktop. **Nenhum comando roda no desktop** além de ler e editar arquivo e do git da árvore.
Toda prova, `bash -n`, `shellcheck`, `python3` e suíte roda no Meow-portatil pela ferramenta da casa
(`mcp__casa__casa_rodar`, `arvore` = esta árvore, `onde` = `Meow-portatil`), que leva a árvore como está, com o
que ainda não foi commitado.

## O que se mediu (25 e 26/12/2026)

| máquina | o que há | o que o `energia.sh` vê hoje |
|---|---|---|
| nitro-5 (Acer AN515-47) | `nbfc` 0.5.3 com a config `Acer Nitro AN515-47 Aurora`, serviço ativo; hwmon `acer` com 2 tacômetros, zero `pwm` | Controle: sim (decisão 75). |
| Desktop (Gigabyte B450M S2H, 5800X, water cooler de 120 mm) | hwmon `it8620` com `pwm1` a `pwm4` e 2 tacômetros; chassi 3 | Nada: o `cuida_da_ventoinha` só pergunta pelo NBFC. |
| Portátil (Acer ANV15-52, BIOS V1.60, kernel 7.3.9) | hwmon `acer` com 2 tacômetros, zero `pwm`; chassi 10; sem `nbfc` | Nada. |

Desktop, lido sem escrever:
- `pwm1`, `pwm2`, `pwm3` em 255 com `pwmN_enable` 1; `pwm4` em 255 com `enable` 0. `fan1_input` 2.288 RPM; `fan2_input` 0.
- Quem os pôs em 255 é o vizinho: `aurora-fan-ultra.service` do Ritual da Aurora, que escreve **uma vez ao subir**,
  não em laço. Antes dele, o instantâneo era 70 com `enable` 2.
- O `pwm1` comanda o que o `fan1` lê: em 12/08, 100 → 1.347 RPM e 255 → 2.319 RPM, 15 a 20 s para acomodar.
- **O automático do chip não engata:** `pwmN_enable` 2 é aceito e nada muda (o kernel diz «Inconsistent trip
  points»). A curva só existe por laço em espaço de usuário.
- **A polaridade já veio invertida** depois de um `rmmod it87 && modprobe`: 0 → 2.335 RPM, 255 → 923 RPM. Invertido,
  255 não para a ventoinha, só a deixa lenta: o tacômetro acima de 200 RPM não acusa.
- O kit do water cooler tem ventoinha de 4 pinos (700 a 2.200 RPM) e bomba de 3 pinos (2.100 RPM). 2.288 RPM cabe nas
  duas faixas: **não se sabe se o `fan1` é a ventoinha do radiador ou a bomba**, nem onde a bomba está ligada.
- `Tctl` do `k10temp` igual ao `temp3` do `it8620` (62 °C nas duas leituras). O processador encosta em 90 °C em jogo.

Portátil:
- A config oficial do NBFC para o modelo existe (nbfc-linux, PR #260), mas **não vale neste BIOS**. Lido três vezes
  com `ec_sys` sem escrita: as rotações em `0x5C` e `0x6A` batem com o hwmon; `0xBE` lê `0x00` com o firmware no
  automático (a config espera `0xE0`); `0x49` e `0x4A` leem 0 com as ventoinhas a 4.000 RPM. O NBFC mandaria num
  registrador que o firmware não obedece.
- O `acer_wmi` do kernel 7.3 tem controle de ventoinha por WMI (`ACER_CAP_PWM`, bit 12: `pwm1`, `pwm2`,
  `pwmN_enable` 2 automático, 1 manual, 0 turbo), mas só o liga para modelos com entrada própria. O ANV15-51 entrou no
  kernel principal em 13/10/2026; o ANV15-52 não tem entrada.
- O parâmetro `force_caps` do módulo substitui a máscara de capacidades. Pela leitura do código, a de hoje seria
  `0xC26` e com o PWM `0x1C26`. **Derivado do código, não medido.**
- A opção de hoje (`options acer_wmi predator_v4=1`) é do Meow: `/etc/modprobe.d/meowsystem-acer-wmi.conf`, decisão 73.
- A trava de carga vem do `acer-wmi-battery` (`health_mode` 1), outro módulo. No nitro-5, um teste do Linuwu-Sense
  em 08/12 a soltou sem a leitura mudar.

Nos três: o applet Modo performance (`meowsystem-performance`, 0.5.3) mostra o bloco Ventoinhas onde o `estado` tem
as linhas `ventoinha_<perfil>=` e só aceita `original`, `moderada` e `silenciosa`. O giro ele lê direto do hwmon.

## Causa

1. O `cuida_da_ventoinha` (`scripts/energia.sh`) só reconhece um tipo de controle, o NBFC com config do modelo. O
   desktop tem `pwm` desde agosto e fica de fora.
2. As duas curvas são uma tabela dentro do `derivar_curva` (`CURVAS`). Ninguém escolhe os pontos.
3. No portátil o controle que o firmware obedece é o do fabricante, e o kernel não o mostra para este modelo.

## A cura na origem

- **Dois tipos de controle, `nbfc` e `pwm`.** A porta de um fabricante entra como `pwm` quando o kernel a mostra num
  hwmon, e não entra enquanto não mostrar.
- **`pwm` só com mapa provado nesta máquina.** Existir `pwmN` não basta: o Meow nunca escreve em canal que ninguém
  provou, nem em canal de bomba.
- **Os pontos são de quem usa,** revalidados por quem roda como root.
- **`original` é o que a máquina tinha antes do Meow.** Toda falha volta a ele.
- **Registrador de controlador embarcado nunca se escreve às cegas.** Notebook sem `pwm` nem NBFC recebe a explicação
  e nada escrito.

### O piso e a volta automática (valem nas três tarefas)

| regra | valor |
|---|---|
| Piso de giro no tipo `pwm` | 40% (é o ponto medido no desktop: 100 de 255 → 1.347 RPM) |
| Piso de giro no tipo `nbfc` | 20% (o que a `silenciosa` de hoje já usa) |
| 100% obrigatório | No `pwm`, até 10 °C antes do limite da fonte de temperatura (`tempN_crit`; sem ele, 90 °C). No `nbfc`, como hoje: 4 °C antes da `CriticalTemperature`. |
| Subida e descida | Sobe na volta em que a temperatura passa o degrau. Desce só depois de 30 s abaixo da volta do degrau. |
| Valor de teste de um canal | Sempre na faixa do meio (40% a 60% da escala), a 25 unidades ou mais do valor de hoje. Nunca zero, nunca um extremo: é seguro nas duas polaridades. |
| Condição para provar | Temperatura abaixo de 60 °C e nenhuma curva no ar. |

Volta ao `original`, sem perguntar, quando:
1. um tacômetro provado lê abaixo de 200 RPM;
2. a leitura de temperatura vem vazia ou não é número;
3. o chip, o caminho do dispositivo ou a lista de canais não são os do mapa;
4. o tacômetro anda ao contrário do sinal do mapa (ver «sinal trocado», tarefa 2);
5. o laço sai, por qualquer motivo (`trap` e `ExecStopPost`);
6. o `aplicar` encontra curva no ar e laço morto.

Nos casos 1 a 4 a curva fica recusada até o próximo boot ou até um `meow ventoinhas` novo, e o `aplicar` acusa
(`falha`), no molde da recusa do `platform_profile` (`RECUSA`, `chave_da_recusa`).

**Teto térmico, que não é volta ao `original`:** a 5 °C do limite, todo canal provado como ventoinha vai a 100%,
seja qual for a curva, e só volta a ela 15 °C abaixo. Num notebook o `original` é o automático do firmware, que
pode girar menos que o 100% do Meow: por isso o calor não devolve o controle.

## O que já existe e serve de molde

- `scripts/energia.sh` (979 linhas): bloco da ventoinha das linhas 617 a 725 (`nbfc_escolhida` até
  `devolver_ventoinha`); o `estado` imprime `ventoinha=` e `ventoinha_<perfil>=` (linha 814).
- **O laço do turbo** (`turbo`, linha 474) é o molde do laço novo: sem processo novo por volta (só `read` do bash),
  `trap turbo_devolver EXIT`, PID em `$LACO`, modo lido de um arquivo em `$VAR` a cada volta, pausa por
  `read -t`. A unidade é `dados/ponte/meowsystem-energia-turbo.service` (`ExecStopPost` devolve).
- **O `/sys` falso já existe:** fora do root, `SYS="${MEOW_ENERGIA_SYS:-/sys}"`, `VAR="${MEOW_ENERGIA_VAR:-…}"`,
  `NM_RAIZ`, `CONF`. Variável nova entra nos dois ramos do cabeçalho: no root com o caminho fixo, no teste com o
  `MEOW_ENERGIA_*`.
- `tests/energia-turbo.sh` prova um laço sem `sleep` de sorte: `mkfifo` no arquivo que o laço lê, o teste alimenta
  uma volta por vez, e `MEOW_ENERGIA_TURBO_VOLTAS` encerra.
- `tests/energia.sh`, seção 14 (linha 1014): a máquina falsa com NBFC (`com_nbfc`, `confere_curva`, `giro_no_nbfc`).
- A ponte root (`scripts/ponte_root.sh`): verbo é uma entrada do `case`, sem argumento livre (`energia-aplicar`,
  linha 607; `acer-instalar`, linha 613).
- `scripts/meow`, `cmd_ventoinhas` (linha 3160): grava a chave com `meow_conf_definir` e pede `energia-aplicar`.

**Armadilhas já medidas neste código:**
- O `valor_da_chave` apaga todo espaço do valor. Os pontos se separam por **vírgula**.
- Linha nova do `estado` não pode começar por `ventoinha_`: o applet lê `ventoinha_<perfil>`.
- As tabelas de hoje têm piso de 35% e 20%: abaixo do piso do `pwm`. O padrão do `pwm` é outra tabela (tarefa 2).
- O `derivar_curva` é a única chamada de `python3` do bloco; o laço não pode chamar processo por volta.
- O gancho de commit troca palavras, às vezes dentro do código: confira o diff de cada commit.

## Tarefa 1: os pontos da curva são de quem usa

**Faz.** Duas chaves novas no `meow.conf`, `ENERGIA_PONTOS_MODERADA` e `ENERGIA_PONTOS_SILENCIOSA`. Formato:
`"35,55:50,65:70,75:85,82:100"` (o piso, depois `temperatura:giro`). Vazia ou ausente: vale a tabela de hoje, byte a
byte. O subcomando `meow ventoinhas pontos <curva> [<pontos>|padrao]` mostra, grava e aplica.

**Regras da validação** (uma função do `energia.sh`, em bash, que devolve os pontos normalizados ou nada):
- só dígitos, vírgula e dois-pontos; de 2 a 6 pontos além do piso;
- temperatura estritamente crescente, de 30 a 95; giro que nunca desce, do piso do tipo a 100;
- o último ponto é 100% e respeita a regra do «100% obrigatório»;
- a volta de cada degrau é a subida menos 7 °C;
- recusada: vale o padrão do tipo, e o `aplicar` acusa com o motivo (`falha "ventoinha: ENERGIA_PONTOS_… recusada: …"`).

**Arquivos.** `scripts/energia.sh` (a validação; o `derivar_curva` recebe os pontos em vez de ler a tabela; uma linha
`curva_<nome>=<pontos>` no `estado`), `scripts/meow` (`cmd_ventoinhas`, a ajuda), `meow.conf.exemplo` (as duas
chaves, com `# @` e `# >`), `dados/contratos/chave-etapa.tsv`, `dados/zsh/_meow`, `scripts/energia_etapa.sh` (a
linha `conf:` da ajuda), `tests/energia.sh` (seção 14).

**O teste que morde** (`tests/energia.sh`, máquina falsa com NBFC):
1. sem as chaves, a derivada é idêntica à de hoje (os testes «a moderada só troca os limiares» e os dois de
   `giro_no_nbfc` seguem verdes **sem serem tocados**);
2. com pontos próprios, a derivada traz exatamente esses limiares e os registradores intactos;
3. cada forma inválida é recusada, uma por caso: temperatura que desce, giro que desce, giro abaixo do piso, sem
   100%, 100% tarde demais, um ponto só, e lixo (`$(id)`, `;`, letra). Em todas: derivada igual ao padrão, `FALHOU`
   na saída, nenhum comando novo no `chamadas.log`;
4. a 2ª passada do `aplicar` não escreve nem imprime;
5. `meow ventoinhas pontos moderada <pontos>` grava a chave e pede `energia-aplicar`; `padrao` a esvazia.

**Pronto quando:** os cinco passam; arrancada a validação, o 3 reprova (diga no commit qual linha arrancou e o que
ficou vermelho); `tests/decisoes.sh` verde; no nitro-5 nada muda sem a chave.

## Tarefa 2: o tipo `pwm`, o laço e a unidade

**Faz.**
1. `tipo_da_ventoinha` devolve `nbfc` (as condições de hoje), senão `pwm` (o mapa vale), senão nada. Com os dois, o
   `nbfc` vence. `cuida_da_ventoinha` passa a ser «há tipo».
2. **O mapa**, `$VAR/ventoinha-mapa` (`/var/lib/meowsystem/ventoinha-mapa`), em linhas `chave=valor` que o bash lê
   sem processo: o nome do chip, o caminho do dispositivo (o `readlink` do `device`: o número do `hwmonN` muda entre
   boots), a classe (`desktop` ou `notebook`, do `dmi/id/chassis_type`), o limite, as fontes de temperatura, e por
   canal: o tacômetro, o sinal (`normal` ou `invertido`), o papel (`ventoinha`, `bomba`, `nao-provado`), e o valor e o
   modo do instantâneo. Nesta tarefa o teste escreve o mapa à mão; quem o grava de verdade é a tarefa 3.
3. `aplicar_ventoinha` no `pwm`: valida os pontos do perfil e grava nome e pontos normalizados em
   `$VAR/ventoinha-curva`, só se mudou. O laço lê esse arquivo, nunca o `meow.conf`.
4. **O laço** `energia.sh ventoinha`, no molde do `turbo`. A cada volta (2 s): lê a curva; lê as fontes e fica com a
   mais alta; decide o degrau pelas regras do piso e da volta automática; escreve `pwmN_enable` 1 e o `pwmN` (espelhado
   no canal invertido) só nos canais de papel `ventoinha`, e só quando o que está no `sysfs` é diferente. Com a
   curva `original`, devolve o instantâneo uma vez e fica parado.
5. Verbos novos: `ventoinha` (o laço), `ventoinha-aqui` (rc 0 se o tipo é `pwm`), `ventoinha-devolver`. O
   `ventoinha-original` que o desinstalar já chama passa a cobrir os dois tipos e apaga o mapa e a curva.
6. A unidade `dados/ponte/meowsystem-energia-ventoinha.service`, igual à do turbo, instalada e ligada só onde
   `ventoinha-aqui` diz sim (o `install.sh` já faz assim com `turbo-aqui`).
7. **Sinal trocado.** Se o laço sobe o valor e o tacômetro provado cai 15% ou mais depois de acomodar (ou o
   contrário), o mapa venceu: o laço para de comandar, deixa o canal no valor que dá **mais** giro entre o
   instantâneo e o espelho dele (conferido no tacômetro), e o `estado` passa a dizer que o mapa pede o `criar` de novo.
8. **Padrão do `pwm`** (chaves vazias), pela temperatura mais alta das fontes:
   `moderada` = `45,62:60,68:80,75:100`; `silenciosa` = `40,62:50,68:65,75:85,80:100`.
9. No `estado`: `ventoinha=` e `ventoinha_<perfil>=` aparecem no `pwm` como no `nbfc`; uma linha nova
   `controle_ventoinha=nbfc|pwm`.
10. **A porta do Acer.** Chave `ENERGIA_ACER_PWM` (`nao` por padrão; ou uma máscara, `0x…`). Com máscara válida, o
    `acer-instalar` escreve `options acer_wmi predator_v4=1 force_caps=<máscara>` no arquivo da decisão 73, e o
    `estado_do_acer` acusa `acer_opcao=falta` quando o arquivo não é o esperado. Válida: `^0x[0-9a-fA-F]{1,5}$`, com
    os bits `0x1000`, `0x800` e `0x400`, e só onde o módulo tem o parâmetro `force_caps`. **O Meow não recarrega
    módulo:** vale no boot seguinte. O valor só entra no `meow.conf` dela depois da prova no aparelho.
11. A decisão 77, a linha da FRONTEIRA e as `cobre 77` do `tests/decisoes.sh`, no mesmo commit do código que leem.

**Arquivos.** `scripts/energia.sh`, `dados/ponte/meowsystem-energia-ventoinha.service` (novo), `install.sh`
(`etapa_ponte_root`: instalar, ligar, desligar e apagar, ao lado do turbo, linhas 782 a 967),
`scripts/lib/desinstalar.sh`, `scripts/ponte_root.sh` (`acer-instalar` e as listas de unidades),
`tests/energia-ventoinha.sh` (novo, registrado no `tests/todos.sh`), `tests/energia.sh` (o Acer),
`tests/ponte-reparo.sh` e `tests/ponte-so-reserva.sh` (as listas de unidades, que são texto exato),
`tests/decisoes.sh`, `docs/DECISOES.md`, `docs/FRONTEIRA.md`, `dados/contratos/chave-etapa.tsv` (a chave do Acer),
`scripts/meow` e `meow.conf.exemplo` (a chave do Acer e o texto «onde o NBFC as comanda»).

**O teste que morde** (`tests/energia-ventoinha.sh`; hwmon de mentira em `$d/sys/class/hwmon`, a fonte de
temperatura num `mkfifo` para andar uma volta por vez, o tacômetro num arquivo que o teste escreve entre voltas):
1. há `pwm1` e não há mapa: o `estado` não fala de ventoinha e nenhum `pwm` muda;
2. mapa válido, curva `moderada`: sobe na volta em que a temperatura passa o degrau; desce só depois de 30 s abaixo;
3. canal invertido recebe o valor espelhado;
4. canal `bomba` e canal `nao-provado` terminam o teste com o valor de sentinela intacto;
5. tacômetro abaixo de 200 RPM: instantâneo de volta, recusa gravada, o `aplicar` seguinte acusa e não rearma;
6. leitura de temperatura vazia: instantâneo de volta;
7. temperatura a 5 °C do limite: 100% nos canais de ventoinha com a `silenciosa` no ar, e a curva só retorna
   15 °C abaixo;
8. o nome do chip mudou: mapa não vale, nada escrito;
9. sinal trocado: o laço para e o canal fica no valor de mais giro;
10. `TERM` no laço e `ventoinha-devolver`: instantâneo de volta, PID apagado;
11. NBFC e mapa juntos: o `nbfc` vence e o laço não escreve;
12. um vizinho reescreve 255 no meio: o laço corrige na volta seguinte;
13. curva no ar e laço morto: o `aplicar` devolve o instantâneo;
14. a 2ª passada do `aplicar` é vazia;
15. a unidade tem o `ExecStart` e o `ExecStopPost` certos, e o `install.sh` e o desinstalador a citam (como o
    `tests/energia-turbo.sh`, linhas 243 a 250);
16. Acer: chave `nao` deixa a linha de hoje; máscara válida escreve a linha com `force_caps`; máscara sem o bit do
    PWM, lixo, ou módulo sem o parâmetro: linha de hoje e nada chamado.

**Pronto quando:** os dezesseis passam, cada rede com a sua mutação (tirada a rede, o teste dela reprova);
`./tests/todos.sh --portatil` verde; a 2ª passada do `install.sh --etapa ponte_root,energia` não escreve nada (quem
roda é quem coordena, não o agente).

## Tarefa 3: o assistente `meow ventoinhas criar`

**Faz.**
1. **Achar, só lendo:** canais, tacômetros, temperaturas, classe. Mostra o que achou.
2. **Sem `pwm` e sem NBFC** (o portátil de hoje): diz que não há controle que o Meow possa provar, em duas linhas,
   e sai com `MEOW_SEM_DEPENDENCIA`. Não chama a ponte.
3. **Provar um canal por vez**, pelo root: `energia.sh ventoinha-provar <pwmN>` guarda o valor e o modo, escreve o
   valor de teste, espera acomodar (20 s; no teste, uma variável `MEOW_ENERGIA_*`), lê todos os tacômetros e
   devolve, com `trap` para devolver também se morrer. Imprime o que cada tacômetro fez.
   - caiu 15% ou mais: provado, sinal `normal`, ligado àquele tacômetro;
   - subiu 15% ou mais: provado, sinal `invertido`;
   - nenhum mudou: o assistente pergunta o que mudou de som ou de giro. «Nada» ou «não sei»: `nao-provado`.
4. **A pergunta da bomba,** por canal provado: «isto alimenta uma bomba?». Sim: papel `bomba`.
5. **Gravar o mapa** pelo root: `energia.sh ventoinha-gravar` monta o arquivo a partir das provas que ele mesmo
   guardou em `/run`, e aceita de fora só o rótulo de cada canal. **Quem usa nunca escreve o conteúdo do mapa.**
6. **Os pontos:** mostra o padrão do tipo e deixa trocar (as chaves da tarefa 1).
7. **Dez minutos de prova,** em primeiro plano: a curva nova no ar, uma linha por minuto (temperatura e giro).
   Passou: grava as chaves. Qualquer rede da volta automática, ou Ctrl+C: `original`, e nenhuma chave gravada.
8. `meow ventoinhas esquecer`: `original` e mapa apagado.
9. Verbos na ponte, cada um com os argumentos conferidos por lista: `ventoinha-provar` (`pwm[1-9]`),
   `ventoinha-gravar` (pares `pwm[1-9]=ventoinha|bomba|nada`), `ventoinha-esquecer`.

**Arquivos.** `scripts/meow` (`cmd_ventoinhas`, ajuda), `scripts/energia.sh` (os três verbos), `scripts/ponte_root.sh`
(os três verbos, o `sudoers` gerado e a lista impressa, linhas 685 e 702), `dados/zsh/_meow`,
`tests/energia-ventoinha.sh`, `README.md` e `README.en.md` se citarem o comando.

**O teste que morde** (o mesmo arquivo; o tacômetro responde ao `pwm` por uma «planta» de bash que o teste sobe, uma
regra por cenário):
1. notebook só com tacômetros: explica, rc `MEOW_SEM_DEPENDENCIA`, e o `sudo` falso não foi chamado;
2. desktop com canal normal: mapa com sinal `normal` e o tacômetro certo;
3. canal invertido: mapa com `invertido`;
4. canal sem tacômetro e resposta «nada»: `nao-provado`;
5. resposta «bomba»: papel `bomba`;
6. 60 °C ou mais, ou curva no ar: recusa provar e não escreve;
7. o histórico de valores que a planta viu nunca sai da faixa do meio, com o canal partindo de 0, 70, 128 e 255;
8. assistente morto no meio da prova: o canal volta ao valor e ao modo de antes;
9. prova de dez minutos reprovada (a planta derruba o tacômetro): `original`, e as chaves `ENERGIA_PONTOS_*`
   não mudaram;
10. cada verbo da ponte recusa argumento fora da lista (`pwm1;id`, `../x`, `pwm10`, rótulo desconhecido);
11. `esquecer`: instantâneo de volta, mapa e curva apagados, o `estado` para de falar de ventoinha.

**Pronto quando:** os onze passam com as mutações; `./tests/todos.sh` verde na máquina; a ajuda
(`meow ventoinhas --help`) lista `criar`, `pontos` e `esquecer`.

## A decisão 77 e a FRONTEIRA (texto proposto)

Linha nova em `docs/DECISOES.md`:

> | 77 | As ventoinhas seguem o perfil de energia onde há controle provado, e quem usa desenha a curva da própria máquina. Dois tipos: `nbfc` (a decisão 75) e `pwm`, o canal `pwmN` de um hwmon do kernel com mapa provado nesta máquina em `/var/lib/meowsystem/ventoinha-mapa`; existir o `pwmN` não basta, e com os dois o `nbfc` vence. O mapa só nasce do `meow ventoinhas criar`: um canal por vez, abaixo de 60 °C, o valor de teste sempre na faixa do meio (nunca zero nem extremo), 20 s, leitura dos tacômetros e volta ao valor de antes; canal cujo tacômetro não seguiu e que quem usa não reconheceu fica não provado, canal de bomba fica como está, e nenhum dos dois recebe curva. Os pontos são de quem usa: chaves `ENERGIA_PONTOS_MODERADA` e `ENERGIA_PONTOS_SILENCIOSA` (o piso e pares temperatura:giro; vazias, valem as tabelas do tipo), revalidadas pelo `energia.sh` (só números, temperatura crescente, giro que não desce, piso de 40% no `pwm` e de 20% no `nbfc`, 100% até 10 °C antes do limite no `pwm`); recusadas, vale o padrão e o `aplicar` acusa. `original` é o que a máquina tinha antes do Meow: o valor e o modo de cada canal no instantâneo do mapa. No `pwm` quem aplica é o laço `energia.sh ventoinha` da unidade `meowsystem-energia-ventoinha.service`, sem processo novo por volta: sobe na hora, desce depois de 30 s abaixo do degrau, vai a 100% a 5 °C do limite, e volta ao `original` com tacômetro provado abaixo de 200 RPM, leitura vazia, chip ou canais diferentes do mapa, tacômetro andando ao contrário do sinal do mapa, e ao sair. Registrador de controlador embarcado nunca se escreve às cegas: notebook sem `pwm` nem NBFC recebe a explicação e nada escrito. Em Acer, a chave `ENERGIA_ACER_PWM` (`nao`, ou a máscara provada no aparelho) acrescenta `force_caps` à opção do `acer_wmi` da decisão 73, e vale no boot seguinte | sim de 26/12/2026 (AskUserQuestion): «portátil e o assistente» |

Na decisão 75 trocam-se duas frases, com o mesmo sim citado ao lado do de 17/12:
- «só com os limiares trocados» ganha «(os das chaves da decisão 77; sem elas, os de antes)»;
- «e só aparece onde há NBFC» vira «e só aparece onde há as linhas `ventoinha_*` do `estado`».

Linha nova em `docs/FRONTEIRA.md`, depois da linha da decisão 76:

> | `/var/lib/meowsystem/ventoinha-mapa` (o mapa provado dos canais), `/var/lib/meowsystem/ventoinha-curva` (a curva no ar), `/run/meowsystem-energia-ventoinha` (o PID do laço), `/etc/systemd/system/meowsystem-energia-ventoinha.service` (só onde o mapa vale) e, enquanto o laço está de pé e a curva não é `original`, o `pwmN` e o `pwmN_enable` dos canais provados como ventoinha | **Meow** (decisão 77), pela ponte root; canal não provado e canal de bomba o Meow não escreve; ao parar, o laço devolve cada canal ao valor e ao modo do instantâneo; onde um vizinho fixa as ventoinhas no boot (o `aurora-fan-ultra` do Ritual), esse estado é o `original`: o Meow não desliga nada no vizinho e reescreve o canal provado que o vizinho sobrescrever com a curva no ar |

Na linha da decisão 76 da FRONTEIRA, «a ventoinha da placa-mãe não se escreve» vira «o laço do turbo não escreve em
ventoinha» (a decisão 76 não muda; a frase solta passaria a contradizer a 77).

## O que só depende dela: a página única (leitura final, 26/12)

Esta página junta o que só ela faz ou decide, das três tarefas. O porquê de cada linha está nas seções «saído da
Tarefa 2» e «saído da Tarefa 3», mais abaixo; o comando de cada prova está em «O que só se prova no aparelho».
A lista «Dúvidas que só ela responde», no fim do arquivo, é a de quando a tarefa foi escrita: esta página a
substitui.

**Se ela não fizer nada, nada muda.** O desktop e o portátil seguem sem mapa, portanto sem curva e sem nenhuma
escrita em ventoinha (o desktop continua a 100% fixo, pelo `aurora-fan-ultra`). O nitro-5 segue com a curva de
hoje, desde que a chave do gesto 2 esteja escrita no `meow.conf` dele. Integrar o código não espera por nada
desta página.

### 1. Os gestos dela, na ordem

| # | máquina | o gesto | quando | o que fica parado sem ele |
|---|---|---|---|---|
| 1 | desktop | Olhar, com o PC desligado, onde termina o cabo que sai do bloco da bomba: no CPU_FAN sozinho, no CPU_FAN em Y com a ventoinha do radiador, noutro conector da placa ou num plugue da fonte. E o que está ligado em SYS_FAN1 e em SYS_FAN2. Guia: `~/.config/zsh/hardware/meowsystem/pendencias/2026-12-26-cabo-da-bomba/index.html` | Antes de qualquer `criar` no desktop | O desktop inteiro. Até lá ninguém prova o `pwm1` |
| 2 | nitro-5 | Dizer se o André é avisado antes, e deixar conferir a chave dele: `grep ENERGIA_CURVA_DESEMPENHO ~/.config/meow/meow.conf` | Antes de o bloco chegar ao nitro-5 | Sem a linha escrita lá, o Desempenho dele passa de `original` a `forte` sozinho |
| 3 | portátil | Ficar perto dele, parado e na tomada, enquanto quem coordena roda os passos 3 e 4 do roteiro (o perfil de energia some por uns segundos na troca do módulo; depois são duas provas de 40 s e dez minutos de curva) | Depois do bloco integrado | A curva do portátil |
| 4 | portátil | No dia seguinte, na tomada: olhar se a carga parou em 80% | Um dia depois do gesto 3 | A decisão B (a linha permanente) |
| 5 | desktop | `meow ventoinhas criar`, com o jogo fechado. É ela ao teclado: a pergunta «o que mudou de som?» só o ouvido dela responde | Depois do gesto 1 e do primeiro «Instalar tudo» | A curva do desktop |
| 6 | desktop e portátil | `meow ventoinhas desempenho forte` | Depois do mapa e do segundo «Instalar tudo» | **Sem este gesto a curva só entra fora do Desempenho** (o portátil na bateria, ou ela escolhendo Equilibrado ou Economia). Na tomada as duas máquinas ficam no Desempenho, e a chave dele, pelo que a Tarefa 2 leu, está escrita em `original` desde 17/12 |
| 7 | desktop | Uma sessão de jogo com a curva no ar, e dizer quanto se ouve em repouso | Depois do gesto 6 | Só o veredito dela: vale ou não vale |

O «Instalar tudo» roda duas vezes em cada máquina, antes do `criar` e depois dele, e as duas pedem a senha (a
ponte root muda na primeira; a unidade do laço entra na segunda). Quem coordena roda com o askpass; ela só digita
se o askpass não responder.

### 2. O que ela responde no `criar` do desktop

Depende do que ela viu no gesto 1. Enter sempre pula o canal, e canal pulado nunca é escrito.

| o que ela viu | `pwm1` (CPU_FAN) | `pwm2` e `pwm3` (um deles deve ser o SYS_FAN1, o hub das cinco ventoinhas do gabinete; qual, só o ouvido diz) | `pwm4` |
|---|---|---|---|
| O cabo da bomba termina no CPU_FAN, sozinho ou em Y | Enter | `s` em cada um. Na pergunta do som: `b` se o gabinete ficou mais quieto, `a` se ficou mais forte, `n` se nada mudou. Na pergunta da bomba: `n` | Enter |
| A bomba termina noutro lugar, e o CPU_FAN só tem a ventoinha do radiador | `s`. A tela tem de dizer «o pwm1 comanda o fan1, com sinal normal». Na pergunta da bomba: `n` | Igual à linha de cima, menos no conector em que a bomba estiver: nesse, Enter | Enter |
| Não deu para ver | Enter | Enter | Enter |

Na pergunta do som, `s` não é resposta (nas outras perguntas `s` é «sim»): quem digitar `s` ali deixa o canal sem
curva. Na dúvida entre `b` e `a`, responder `n`: resposta trocada dá curva ao contrário nas ventoinhas do
gabinete, e não há leitura de rotação que acuse (decisão C).

### 3. Decisões que ela ainda não tomou

| | a decisão | o lado de hoje | o que fica parado |
|---|---|---|---|
| A | Onde está a bomba (gesto 1) | Ninguém sabe | O desktop |
| B | A linha com `force_caps` fica permanente no `modprobe.d` do portátil? | Não fica: a chave `ENERGIA_ACER_PWM` nasce em `nao` | Sem ela o portátil perde os canais a cada reinício, e a curva com eles. É pergunta para depois do gesto 4 |
| C | Canal que não mostra a rotação (o hub do gabinete) recebe curva pelo que ela ouviu? | Recebe: `b` ou `a` na pergunta do som | Se ela disser que não, as cinco ventoinhas do gabinete seguem fixas como hoje e só o canal com rotação ganha curva |
| D | A prova de canal pede menos de 60 °C, e o desktop leu 62 °C em uso nas duas medidas de 25/12 | Recusa a 60 °C ou mais | Se parado ele não baixar de 60 °C, o `criar` não prova canal nenhum no desktop |
| E | O André é avisado antes de o bloco chegar ao nitro-5? | Ninguém avisou | O «Instalar tudo» do nitro-5 |
| F | Ela lê o texto das decisões 75 e 77 antes de integrar? | A 75 mudou em quatro pontos; a 77 é nova | Nada: é só o registro. Se ela quiser ler, é antes da integração |

### 4. Escolhas em que o código já tomou um lado

Nenhuma trava nada. Ela confirma ou troca; a troca é pequena em todas. O número é o do item na seção de origem.

| a escolha | o lado de hoje | onde está o detalhe |
|---|---|---|
| Os pontos de fábrica da `forte` | `50,58:65,64:85,70:100` no `pwm` (65% com o desktop em repouso a 62 °C) e `45,50:60,60:80,70:90,78:100` no `nbfc` | Tarefa 2, item 1 |
| Os dez minutos de prova da curva | Dez minutos, com a silenciosa; reprovados ou interrompidos, o mapa é apagado junto | Tarefa 3, itens 3 e 4 |
| Sinal trocado, canal sem rotação | Fica no meio da escala (128 de 255); a conferência passa 20 s em cada extremo | Tarefa 2, item 2 |
| O módulo do chip recarregado com a curva no ar | Devolve o valor de antes (255 no desktop) e recusa a curva até o reinício | Tarefa 2, item 3 |
| O que rearma uma curva recusada | O próximo boot, ou um valor diferente numa das seis chaves | Tarefa 2, item 4 |
| Canal que não aceita o valor escrito | Só um aviso no diário | Tarefa 2, item 11 |
| A volta de cada degrau na silenciosa do `nbfc` | 8 °C abaixo com os pontos de fábrica (como sempre foi); 7 °C com pontos próprios, mesmo iguais aos de fábrica | Tarefa 1; preso por teste |
| Chave de pontos fora da regra | Vale a curva de fábrica, e todo `aplicar` sai com erro (o do timer de dez minutos também) até ela consertar; o `estado` não avisa, quem avisa é o `meow ventoinhas pontos <curva>` | Tarefa 1 |
| Quatro campos novos no painel | «Pontos da curva forte», «da moderada», «da silenciosa» e «Ventoinhas do Acer pelo kernel», todos de texto | Tarefa 2, item 7 |
| A miniatura Modo performance 0.5.3 não conhece a `forte` | Fica como está; a tela é outro bloco | Tarefa 2, item 1 |
| O assistente | Quatro verbos na ponte; pergunta antes de cada canal; letras `b` e `a`; 40 s por canal; canal no automático provado em dois valores; canal com a ventoinha parada não vira curva; «não sei se é bomba» fica sem curva; a unidade tenta dez vezes e desiste | Tarefa 3, escolhas 1, 5 a 8 e 10 a 13 |
| A frase da prova na decisão 77 | «20 s nele depois de 20 s parado para a rotação assentar (o canal que está no automático passa por dois valores do meio, 20 s em cada)», no lugar de «20 s» | Leitura final |

## O que só se prova no aparelho, com ela

**Nenhum agente escreve em `/sys` de verdade, recarrega módulo nem roda o `install.sh` com o HOME real.** Tudo
abaixo é de quem coordena, com ela, depois do bloco integrado. Cada item diz o que se espera e como se desfaz.

### O roteiro, com os comandos (leitura final, 26/12)

Vale depois de o ramo estar integrado e de a árvore de uso de cada máquina tê-lo recebido
(`/mnt/Apate/Desenvolvimento/MeowSystem`). Os números entre parênteses são os das tabelas de origem, mais abaixo.
Em todo passo, `H` é a pasta do chip no `/sys`; o número dela muda quando o módulo é recarregado, por isso a
linha que a calcula se repete.

#### Portátil: o teste do `force_caps`

Na tomada, parado, com ela por perto (gesto 3). Por `ssh portatil` ou no terminal dele.

**Passo 1, o antes (P0). Só lê.**

```
H="$(dirname "$(grep -lx acer /sys/class/hwmon/hwmon*/name)")"; echo "$H"; ls "$H" | grep -E '^(pwm|fan|temp)'
cat "$H"/fan*_input
cat /sys/firmware/acpi/platform_profile /sys/firmware/acpi/platform_profile_choices
rfkill -n -o DEVICE,TYPE,SOFT,HARD | sort
cat /sys/bus/wmi/drivers/acer-wmi-battery/health_mode
cat /sys/class/power_supply/BAT*/capacity /sys/class/power_supply/BAT*/status
cat /etc/modprobe.d/meowsystem-acer-wmi.conf
```

Esperado: nenhum `pwm` na lista; `health_mode` 1; a linha `options acer_wmi predator_v4=1`. Guardar a saída
inteira: é com ela que o passo 3 se compara. O `rfkill` sai ordenado de propósito: em 26/12 só a ordem trocou, e
isso foi lido como diferença.

**Passo 2, a ponte nova (T2-1, T3-1). Pede a senha.**

```
cd /mnt/Apate/Desenvolvimento/MeowSystem
SUDO_ASKPASS=/usr/local/lib/aurora/askpass ./install.sh --etapa ponte_root,energia
./install.sh --etapa ponte_root,energia
/usr/local/lib/meowsystem/ponte_root.sh ajuda | grep ventoinha
ls /etc/systemd/system/meowsystem-energia-ventoinha.service
/usr/local/lib/meowsystem/energia.sh estado | grep -E 'ventoinha|^curva_'
```

Esperado: a primeira passada instala a ponte; a segunda diz «ponte root instalada e liberada sem senha» e não
escreve nada; a ajuda lista os quatro verbos `ventoinha-*`; o `ls` não acha a unidade (sem mapa ela não entra); o
último comando não imprime nada. Nada a desfazer.

**Passo 3, o `force_caps` no ar (P1). Avisar antes: o perfil de energia some por uns segundos.**

```
sudo -A modprobe -r acer_wmi && sudo -A modprobe acer_wmi predator_v4=1 force_caps=0x1c26
H="$(dirname "$(grep -lx acer /sys/class/hwmon/hwmon*/name)")"; ls "$H" | grep -E '^pwm'
cat "$H"/pwm1_enable "$H"/pwm2_enable "$H"/fan*_input
```

E de novo as linhas do passo 1, da segunda em diante. Esperado: `pwm1`, `pwm1_enable`, `pwm2` e `pwm2_enable`;
os dois `enable` em 2 (automático); o perfil, as escolhas, o `rfkill` e o `health_mode` iguais aos do passo 1.
Foi o que deu em 26/12 às 00h42; repete-se porque o módulo foi devolvido logo depois. Nada é escrito em `pwm`
neste passo. Se algo do passo 1 sumiu (P2): parar, e o portátil fica sem curva.
Desfaz: `sudo -A modprobe -r acer_wmi && sudo -A modprobe acer_wmi`, ou um reinício.

**Passo 4, o assistente (P3, T3-9). É a primeira escrita de verdade numa ventoinha.**

```
./scripts/energia.sh ventoinha-achar
meow ventoinhas criar
```

O primeiro comando só lê. Esperado: `classe=notebook`, `nbfc=nao`, `chip=acer`, `limite=100` (o `temp1_crit` do
`coretemp`; se vier 90, o sensor não deu o limite), a linha `fonte=coretemp temp1_input` e talvez linhas
`fonte=acer`, `canal=pwm1 … 2`, `canal=pwm2 … 2`, os dois `taco=` e `mapa=nao`. **Toda fonte tem de ler menos
de 60:** com uma em 60 ou mais o `criar` recusa. Vale olhar se alguma fonte `acer` lê um número parado ou
absurdo.

No `criar`: `s` no `pwm1`. São 40 s (o valor vai a 102 e depois a 153). A tela tem de dizer `fan1: … → … RPM
(subiu)` e «o pwm1 comanda o fan1, com sinal normal». Na pergunta da bomba: `n`. O mesmo no `pwm2`, com o `fan2`.
Nas três perguntas dos pontos: Enter. Depois vêm dez linhas, uma por minuto, com a temperatura, o giro (40%
abaixo de 62 °C) e as duas rotações, e no fim «ventoinhas: mapa provado e curvas prontas».
- Se a tela disser que o `pwm1` comanda o `fan2` (a outra ventoinha acelerou sozinha durante a prova): Enter na
  pergunta da bomba, deixar terminar, e repetir o `criar` com a máquina mais quieta.
- Sem ninguém ao teclado, `printf 's\nn\ns\nn\n\n\n\n' | meow ventoinhas criar` dá as mesmas respostas. Só vale
  se os dois vereditos saírem como acima; a saída mostra.
- Ctrl+C em qualquer ponto devolve os canais; nos dez minutos, apaga também o mapa.

Conferir depois:

```
H="$(dirname "$(grep -lx acer /sys/class/hwmon/hwmon*/name)")"; cat "$H"/pwm1_enable "$H"/pwm2_enable "$H"/fan*_input
cat /var/lib/meowsystem/ventoinha-mapa
ls /run/meowsystem-ventoinha-provas
cat /sys/bus/wmi/drivers/acer-wmi-battery/health_mode
```

Esperado: os dois `enable` de volta a 2 e a rotação variando sozinha; o mapa com `classe=notebook`, `chip=acer` e
as duas linhas `canal=pwmN fanN_input normal ventoinha … 2`; a pasta das provas vazia; `health_mode` 1 (P4, a
primeira metade; a segunda é o gesto 4 dela, no dia seguinte).
Desfaz: `meow ventoinhas esquecer`; um reinício tira o `force_caps`.

**Passo 5, a linha permanente e a unidade (P5, T2-5). Só com a palavra dela (decisão B), e sem reiniciar
entre o passo 4 e este:** com o módulo ainda carregado à mão o mapa vale, e a mesma passada instala a unidade.

```
grep -n ENERGIA_ACER_PWM ~/.config/meow/meow.conf
meow configurar ENERGIA_ACER_PWM
SUDO_ASKPASS=/usr/local/lib/aurora/askpass ./install.sh --etapa ponte_root,energia
./install.sh --etapa ponte_root,energia
cat /etc/modprobe.d/meowsystem-acer-wmi.conf
systemctl is-active meowsystem-energia-ventoinha.service
meow ventoinhas
```

O `grep` tem de achar a linha, com `"nao"` (se não achar, o `meow.conf` ainda não foi migrado: um `meow aplicar`
inteiro a acrescenta). No `configurar`, o valor é `0x1c26` (sem teclado:
`sed -i 's/^\(ENERGIA_ACER_PWM=\)"[^"]*"/\1"0x1c26"/' ~/.config/meow/meow.conf`). Esperado: a linha
`options acer_wmi predator_v4=1 force_caps=0x1c26`; a unidade `active`; a segunda passada sem escrever;
`meow ventoinhas` com «no ar: original», porque o Desempenho do portátil ainda está em `original`. Depois, o
reinício, e:

```
cat /sys/module/acer_wmi/parameters/force_caps
H="$(dirname "$(grep -lx acer /sys/class/hwmon/hwmon*/name)")"; ls "$H" | grep -E '^pwm'
systemctl is-active meowsystem-energia-ventoinha.service
journalctl -b -u meowsystem-energia-ventoinha.service --no-pager | tail -5
/usr/local/lib/meowsystem/energia.sh estado | grep -E 'ventoinha|^acer'
```

Esperado: `7206` (é o `0x1c26`); os quatro arquivos `pwm`; `active` (T3-12); `controle_ventoinha=pwm` e nenhuma
linha `acer_opcao=falta`.
- Se ela disser não à linha permanente: não rodar este passo, e `meow ventoinhas esquecer` antes de reiniciar.
- Se o portátil reiniciar entre o passo 4 e este, o mapa fica guardado e deixa de valer (o `acer` volta sem os
  `pwm`); nada acusa, e a unidade não entra. O caminho é o mesmo passo 5 e, depois do reinício, mais um
  «Instalar tudo», que aí instala a unidade.
Desfaz: `ENERGIA_ACER_PWM` de volta a `nao`, `meow ventoinhas esquecer`, «Instalar tudo» e reinício.

**Passo 6, a curva no ar (gesto 6 dela; T2-6, T2-7, P6, P7).**

```
meow ventoinhas desempenho forte
meow ventoinhas
H="$(dirname "$(grep -lx acer /sys/class/hwmon/hwmon*/name)")"; C="$(dirname "$(grep -lx coretemp /sys/class/hwmon/hwmon*/name)")"
cat "$H"/pwm1_enable "$H"/pwm1 "$H"/fan1_input
carga() { for i in $(seq "$(nproc)"); do timeout 120 yes > /dev/null & done; for n in $(seq 12); do sleep 10; echo "$(cat "$C"/temp1_input) $(cat "$H"/fan1_input) $(cat "$H"/fan2_input)"; done; wait; }
sudo -A systemctl stop meowsystem-energia-ventoinha.service; cat "$H"/pwm1_enable; carga
sudo -A systemctl start meowsystem-energia-ventoinha.service; carga
journalctl -b -u meowsystem-energia-ventoinha.service --no-pager | tail -20
```

Esperado: «no ar: forte»; com o laço de pé, `pwm1_enable` 1 e o valor do degrau (128 abaixo de 58 °C, que é o
piso de 50%); ao parar a unidade, `pwm1_enable` volta a 2 e o valor não é reescrito. Cada `carga` são 120 s com
todos os núcleos ocupados e uma linha a cada 10 s, com a temperatura (em milésimos de grau) e as duas rotações: a
primeira no automático do firmware, a segunda com a curva. É a medida que diz se a curva rende frio ou só
silêncio (P6). O diário não pode ter «FALHOU»; se a temperatura chegar a 95 °C, ele diz «100% a 95 °C» (o limite
do mapa menos 5). Para o P7: `systemctl suspend`, acordar, e de novo
`systemctl is-active meowsystem-energia-ventoinha.service; cat "$H"/pwm1_enable "$H"/pwm1`.
Desfaz: `meow ventoinhas desempenho original`.

#### Desktop: depois da bomba

Só depois do gesto 1 dela, com o jogo fechado e ela ao teclado.

**Passo 1, o antes (T3-2, T3-3). Só lê.**

```
cd /mnt/Apate/Desenvolvimento/MeowSystem
./scripts/energia.sh ventoinha-achar
systemctl is-active aurora-fan-ultra.service meowsystem-energia-turbo.service
```

Esperado: `classe=desktop`, `chip=it8620`, `limite=90`, `fonte=k10temp temp1_input` com a temperatura,
`canal=pwm1 255 1`, `canal=pwm2 255 1`, `canal=pwm3 255 1`, `canal=pwm4 255 0`, `taco=fan1_input` perto de 2.300,
`taco=fan2_input 0` e `mapa=nao`. **Se a temperatura estiver em 60 ou mais, o `criar` recusa todo canal**
(decisão D): fechar o que estiver aberto e esperar; se não baixar, parar aqui e levar o número a ela.

**Passo 2, a ponte nova (T2-1, T3-1).** Os mesmos seis comandos do passo 2 do portátil, com o mesmo esperado. No
desktop a passada também reinicia o laço do turbo, que devolve o máximo da CPU por um instante.

**Passo 3, o assistente (gesto 5 dela; D1, D2, D3, T3-4 a T3-7).**

```
meow ventoinhas criar
```

As respostas são as da tabela 2 da página única. Cada canal provado leva 40 s: 20 s sem mexer em nada e 20 s com
o valor em 140 de 255.
- No `pwm1`, se ela mandar provar: `fan1` de cerca de 2.300 para cerca de 1.600 RPM, «(caiu)», e «o pwm1 comanda
  o fan1, com sinal normal». Ela diz se o som que mudou foi o da ventoinha do radiador.
- No `pwm2` e no `pwm3`: a linha do `fan1` tem de dizer «(nada)», e a tela, «nenhum tacômetro acompanhou». **Se
  disser «(subiu)» e «comanda o fan1», a espera de 20 s não bastou para esta ventoinha:** Enter na pergunta da
  bomba, deixar o `criar` terminar sem gravar esse canal, e o número (`PROVA_ASSENTA`) sobe no código.
- Nos pontos: Enter, ou os pontos dela.
- Nos dez minutos, com a silenciosa: uma linha por minuto; 40% abaixo de 62 °C e 50% de 62 a 67 °C. No fim,
  «ficou 10 min no ar sem nenhuma rede disparar».
- Ctrl+C numa prova de canal devolve o canal na hora; nos dez minutos, devolve e apaga o mapa.

Conferir depois:

```
H="$(dirname "$(grep -lx it8620 /sys/class/hwmon/hwmon*/name)")"; for c in 1 2 3 4; do echo "pwm$c $(cat "$H/pwm$c") modo $(cat "$H/pwm${c}_enable")"; done
cat /var/lib/meowsystem/ventoinha-mapa
ls /run/meowsystem-ventoinha-provas
```

Esperado: os quatro canais como no passo 1 (255 e os modos 1, 1, 1 e 0); no mapa, `ventoinha` só nos canais que
ela reconheceu e `nao-provado` em todo canal pulado; a pasta das provas vazia.
Desfaz: `meow ventoinhas esquecer`.

**Passo 4, «Instalar tudo» de novo (T3-8).**

```
SUDO_ASKPASS=/usr/local/lib/aurora/askpass ./install.sh --etapa ponte_root,energia
./install.sh --etapa ponte_root,energia
systemctl is-active meowsystem-energia-ventoinha.service
meow ventoinhas
```

Esperado: a primeira passada instala e liga a unidade; a segunda não escreve nada; `active`; «no ar: original»,
e os canais seguem em 255, porque o desktop vive no Desempenho e a chave dele está em `original`.

**Passo 5, a curva no ar (gesto 6 dela; T2-2, D5, D6).**

```
meow ventoinhas desempenho forte
meow ventoinhas
H="$(dirname "$(grep -lx it8620 /sys/class/hwmon/hwmon*/name)")"; for c in 1 2 3; do echo "pwm$c $(cat "$H/pwm$c")"; done; cat "$H"/fan1_input
journalctl -b -u meowsystem-energia-ventoinha.service --no-pager | tail -5
sudo -A kill -9 "$(cat /run/meowsystem-energia-ventoinha)"; sleep 3; cat "$H"/pwm1; sleep 35; systemctl is-active meowsystem-energia-ventoinha.service; cat "$H"/pwm1
sudo -A systemctl restart aurora-fan-ultra.service; sleep 5; cat "$H"/pwm1
```

Esperado: «no ar: forte»; a 62 °C a forte pede 65%, que é 166 de 255 nos canais de ventoinha (89 num canal de
sinal invertido); canal pulado e canal de bomba seguem em 255; o diário diz «ventoinha: curva forte» e não tem
«não aceitou». Depois do `kill -9`: 255 em até 5 s (D5) e, meio minuto depois, a unidade `active` e o valor da
curva de volta. Depois de reiniciar o `aurora-fan-ultra`, que escreve 255: o valor da curva de volta em uma volta
do laço (D6).
Desfaz: `meow ventoinhas desempenho original` (para de comandar); `meow ventoinhas esquecer` (apaga o mapa).

**Passo 6, o reinício e o uso (D7, T3-12, D4, D8).** Depois de um reinício:

```
systemctl is-active meowsystem-energia-ventoinha.service
journalctl -b -u meowsystem-energia-ventoinha.service --no-pager
meow ventoinhas
```

Esperado: `active` e «no ar: forte». Se o diário tiver linhas «há mapa provado e o chip it8620 não apareceu no
kernel», o chip demorou no boot e a unidade esperou por ele; é o previsto. Depois, o gesto 7 dela: uma sessão de
jogo (100% antes de 80 °C; o pico não passa do de hoje) e quanto se ouve em repouso.

**Só com a palavra dela, e por último (T2-3):** `sudo -A rmmod it87 && sudo -A modprobe it87` com a curva no ar.
É o gesto que inverteu a polaridade em 12/08; se inverter de novo, as ventoinhas ficam no giro mínimo até o
reinício. O esperado está na linha T2-3. Desfaz: reinício.

#### nitro-5

Depois do gesto 2 dela. Antes e depois do «Instalar tudo» de lá:

```
ssh andre 'grep -n ENERGIA_CURVA_DESEMPENHO ~/.config/meow/meow.conf; /usr/local/lib/meowsystem/energia.sh estado | grep -E "^ventoinha|^curva_|^controle_"; grep -o "\"SelectedConfigId\"[^,]*" /etc/nbfc/nbfc.json; sha256sum /var/lib/nbfc/configs/*Meow*.json'
```

Esperado: as linhas `ventoinha=` e `ventoinha_<perfil>=`, o `SelectedConfigId` e os sha256 das derivadas iguais
antes e depois. Só aparecem a mais, depois, `curva_forte=`, `curva_moderada=`, `curva_silenciosa=` e
`controle_ventoinha=nbfc`. **Se o `grep` da primeira parte não achar a linha, parar antes do «Instalar tudo»:**
sem ela, o Desempenho do André passa a `forte`.

#### A suíte da máquina (T2-8, T3-11)

`./tests/todos.sh`, sem `--portatil`, no desktop, na sessão dela e de preferência antes do `criar`. No notebook já
rodou, pelo serviço da casa (o resultado está em «A leitura final do bloco»); falta lá só o `palco.sh`, que pede
a sessão gráfica: `./tests/todos.sh --so=palco.sh`, num terminal do próprio portátil.
A suíte dá ao `energia.sh` um `/sys` vazio e o `/var/lib/meowsystem` de verdade. Depois de o mapa existir, o
`estado` de dentro da suíte passa a ter a linha `controle_ventoinha_falta=chip`; pela leitura nenhuma prova
depende dela, mas isso não foi rodado em máquina com mapa. Se alguma prova reprovar só depois do mapa, o defeito é da prova, e vai para
quem coordena.

### As tabelas de origem

São as de quando a tarefa foi escrita, com o que cada tarefa acrescentou. O roteiro acima as percorre na ordem
certa; elas ficam como a lista do que se espera de cada item.

### Desktop

| # | o que | esperado | desfaz |
|---|---|---|---|
| D0 | **Ela olha** onde termina o cabo que sai do bloco da bomba (CPU_FAN, SYS_FAN1, cabo Y com a ventoinha do radiador, ou plugue da fonte) e se o SYS_FAN1 está vazio | Uma resposta. Cabo Y no CPU_FAN: o `pwm1` é `bomba` e o desktop **não ganha curva** | Nada foi escrito |
| D1 | Com o jogo fechado: `meow ventoinhas criar`, primeira escrita real no `pwm1` | `fan1` perto de 1.600 RPM com 140; sinal `normal`; ela diz se o som que mudou foi o do radiador | O próprio teste devolve 255; reinício também |
| D2 | A prova de `pwm2` e `pwm3` (sem tacômetro) | Ela ouve ou vê o que muda; «nada» deixa o canal não provado | Idem |
| D3 | Dez minutos de prova, parada | Nenhuma rede dispara; `Tctl` estável | Ctrl+C devolve o `original` |
| D4 | Uma sessão de jogo com a `moderada` | 100% antes de 80 °C; o pico de `Tctl` não passa do que ela tem hoje a 100% fixo | `meow ventoinhas <perfil> original` |
| D5 | `kill -9` no laço | `pwm1` em 255 em até 5 s (`ExecStopPost`) | |
| D6 | `systemctl restart aurora-fan-ultra` com a curva no ar | O laço retoma o valor da curva em uma volta | |
| D7 | Reinício | O `aurora-fan-ultra` põe 255, o laço assume depois; a conferência dele no tacômetro (20 s) não acusa | |
| D8 | Quanto se ouve | Ela diz se a diferença em repouso vale: as cinco ventoinhas do gabinete seguem a ~1.200 RPM fixas | |

### Portátil

| # | o que | esperado | desfaz |
|---|---|---|---|
| P0 | Antes: anotar `rfkill list`, `platform_profile`, o hwmon `acer` e `health_mode` | A foto do «antes» | |
| P1 | **O `force_caps`**, com ela avisada (o perfil some por segundos): `modprobe -r acer_wmi` e `modprobe acer_wmi predator_v4=1 force_caps=0x1c26` | `pwm1` e `pwm2` aparecem no hwmon `acer`; `pwm1_enable` lê 2; perfil, `rfkill` e teclas como em P0 | Reinício volta ao `modprobe.d` de hoje |
| P2 | Máscara errada (algo de P0 sumiu) | Ajustar o bit que faltou e repetir P1; sem acerto, **o portátil fica sem curva** e nada é gravado | Reinício |
| P3 | `meow ventoinhas criar` | Os dois tacômetros seguem; `pwmN_enable` 2 devolve o automático | O teste devolve; reinício |
| P4 | A trava de carga | `health_mode` 1 antes e depois; no dia seguinte, na tomada, a carga para em 80% | |
| P5 | Só com P1 a P4 verdes: `ENERGIA_ACER_PWM="0x1c26"`, «Instalar tudo», reinício | O `pwm` nasce no boot; `controle_ventoinha=pwm` | `ENERGIA_ACER_PWM="nao"` e reinício |
| P6 | 120 s de carga com a ventoinha no automático e a 100% | Rotação máxima de cada modo e os cortes por calor: mede se a curva rende frio ou só silêncio | |
| P7 | Suspender e voltar com a curva no ar | O laço retoma; ou o firmware volta ao automático e o laço o reassume em uma volta | |

**P0 e P1 rodados por quem coordena em 26/12/2026, 00h42 (na tomada, BIOS V1.60, kernel 7.3.9):**
com `force_caps=0x1c26` o hwmon `acer` ganhou `pwm1`, `pwm1_enable`, `pwm2` e `pwm2_enable`, e os dois
`pwmN_enable` leram **2** (automático). O perfil (`balanced-performance`) e as cinco escolhas ficaram iguais; os
quatro itens do `rfkill` (acer-wireless, acer-bluetooth, hci0, phy0) continuaram lá, sem bloqueio, só em outra
ordem; as rotações seguiram lendo (6.614 e 6.268 RPM). **A máscara serve.** Nada foi escrito em `pwm`. O módulo
foi devolvido ao de sempre (`modprobe -r` e `modprobe acer_wmi`) logo depois, porque a minha comparação tratou a
troca de ordem do `rfkill` como diferença. Falta P3 (escrever um giro médio e devolver), que espera o assistente
da Tarefa 3. P4, o «antes»: `/sys/bus/wmi/drivers/acer-wmi-battery/health_mode` lia **1**, com a bateria em 80 %
carregando; falta ler de novo com o `force_caps` no ar e conferir no dia seguinte.

### nitro-5

É do André. Sem as chaves novas nada muda nele (o `nbfc` vence e a tabela é a de hoje): conferir que o `estado` e a
derivada no ar são os mesmos antes e depois do «Instalar tudo».

O `estado` dele ganha quatro linhas que não existiam, e a conferência tem de descontá-las: `curva_moderada=` e
`curva_silenciosa=` (Tarefa 1), `curva_forte=` e `controle_ventoinha=nbfc` (Tarefa 2). O resto tem de sair idêntico.

**«Nada muda» só vale se o `meow.conf` dele tiver `ENERGIA_CURVA_DESEMPENHO` escrita** (o padrão de 17/12 era
`"original"`). Antes do «Instalar tudo»: `grep ENERGIA_CURVA_DESEMPENHO ~/.config/meow/meow.conf` no nitro-5. Com a
linha lá, o Desempenho dele segue como está. Sem a linha, o `migrar_conf.py` acrescenta a do exemplo novo
(`"forte"`), e o Desempenho do nitro-5 passa a girar pela derivada «Meow forte» no próximo `aplicar`.

### O que a Tarefa 2 deixou para o aparelho (26/12, depois do código)

Nada disto foi rodado: as provas da Tarefa 2 usam um `/sys` de mentira. Quem roda é quem coordena, com ela.

| # | máquina | o que | esperado | desfaz |
|---|---|---|---|---|
| T2-1 | as duas | `install.sh --etapa ponte_root,energia`, duas vezes | A 1ª instala o `energia.sh` novo; a 2ª não escreve nada. Sem mapa, a unidade `meowsystem-energia-ventoinha.service` **não** entra e o `estado` não fala de ventoinha | Nada a desfazer |
| T2-2 | desktop | Depois do mapa (Tarefa 3): `cat /sys/class/hwmon/hwmon*/pwm1` logo depois de o laço escrever | O it8620 devolve o mesmo número que recebeu (o laço aceita até 2 de diferença). Se o diário disser «o pwm1 não aceitou», o chip não obedeceu e a curva não vale | `systemctl stop meowsystem-energia-ventoinha` devolve o instantâneo |
| T2-3 | desktop | `rmmod it87 && modprobe it87` com a curva no ar (é o gesto que já inverteu a polaridade em 12/08) | O hwmon muda de número: o laço para de comandar, **devolve o instantâneo (255, modo 1) ao mesmo chip no número novo** (medido na conferência, no `/sys` de mentira), o `estado` diz `controle_ventoinha_recusa=mapa` e o `aplicar` acusa até o próximo boot ou uma escolha nova. **Olhar o `fan1` logo depois:** se a polaridade veio invertida, 255 é o giro mínimo (923 RPM em 12/08), e fica assim até o reinício, porque com a curva recusada ninguém confere o sinal. Só não se escreve nada quando o chip do mapa não está mais em lugar nenhum (nome ou caminho diferentes). Se o número não mudar e a polaridade inverter, em até 20 s depois do próximo degrau o laço acusa `sinal`, passa 20 s em cada um dos dois valores (o instantâneo e o espelho; um deles é o giro mínimo) e deixa o de mais giro; se o laço sair no meio dessa conferência, os canais ficam em 128 de 255 | Reinício |
| T2-4 | desktop | Com o `sinal` acusado: ouvir as ventoinhas do gabinete (SYS_FAN1, sem tacômetro) | Ficam em 128 de 255 (meio da escala) até o reinício, porque ninguém consegue conferir a polaridade delas | Reinício; `meow ventoinhas criar` |
| T2-5 | portátil | Depois de P5: `cat /etc/modprobe.d/meowsystem-acer-wmi.conf` e `meow doctor` | A linha é `options acer_wmi predator_v4=1 force_caps=0x1c26`; o doctor não acusa «a opção de módulo… não está escrita». Com `ENERGIA_ACER_PWM="nao"` de volta, o próximo «Instalar tudo» devolve a linha de hoje | `ENERGIA_ACER_PWM="nao"`, «Instalar tudo», reinício |
| T2-6 | portátil | Com a curva no ar: `cat pwm1_enable pwm1` no hwmon `acer`, e depois `systemctl stop meowsystem-energia-ventoinha` | Com o laço de pé, `pwm1_enable` 1 e o valor do degrau; ao parar, `pwm1_enable` volta a 2 e **o valor não é reescrito** (o original do portátil é o automático do firmware). Conferir que a rotação volta a variar sozinha | Reinício |
| T2-7 | portátil | Ventoinha parada em repouso (0 RPM no automático) na hora em que o laço assume | O laço só julga o tacômetro 20 s depois de cada troca de giro: não pode acusar `tacometro` na partida | |
| T2-8 | as duas | `./tests/todos.sh` (a suíte da máquina, sem `--portatil`) | Verde. No bloco só rodou a `--portatil`, no notebook | |
| T2-9 | as duas | Logo depois de cada reinício com o mapa feito (junto do D7 e do P5): `systemctl is-active meowsystem-energia-ventoinha` e `meow ventoinhas` | `active`, e «no ar» com a curva do perfil. **Se vier `inactive` sem erro no diário**, o hwmon do chip (o `it87` no desktop, o `acer_wmi` no portátil) apareceu depois de a unidade subir: o laço não achou o mapa valendo, saiu com 0 e o `Restart=on-failure` não o levanta de novo; o boot inteiro fica sem curva e nada acusa. Não foi medido em aparelho nenhum; se acontecer, a cura é do código (o laço esperar o chip na partida), não um gesto dela | `sudo systemctl start meowsystem-energia-ventoinha` levanta na hora |
| T2-10 | as duas | **Não pede gesto; é para reconhecer se acontecer.** O sensor de temperatura do mapa sai do ar com a curva no ar (o hwmon dele some) | O laço devolve o instantâneo na mesma volta e a curva fica recusada (`temperatura`); o bloco Ventoinhas some do applet enquanto o sensor não voltar, porque sem a fonte o mapa não vale para comandar. Corrigido na conferência e provado no `/sys` de mentira: antes o canal ficava no último giro da curva, sem ninguém comandando, até o reinício | Reinício |

## O que só depende dela, saído da Tarefa 2 (26/12)

Cada item diz o que o código faz hoje, por que, e o que muda se ela disser o contrário. Nenhum trava a Tarefa 3.
A conferência da Tarefa 2 (26/12) corrigiu os itens 2 e 3, que diziam o que o código não fazia, e acrescentou
os itens 12 a 14.

### Em uma página

**Gestos que só ela faz** (nenhum agente faz por ela):

| o quê | quando | onde está o detalhe |
|---|---|---|
| Olhar onde termina o cabo da bomba, com o PC desligado | Antes de o desktop ganhar mapa | D0; o guia em `~/.config/zsh/hardware/meowsystem/pendencias/2026-12-26-cabo-da-bomba/index.html` |
| `meow ventoinhas desempenho forte`, uma vez no desktop e uma no portátil | Depois do mapa de cada máquina. Sem esse gesto o Desempenho segue em `original`, porque a chave já escrita vale | item 1 |
| Dizer ao André (ou não) antes do «Instalar tudo» do nitro-5, e conferir a chave dele | Antes de o bloco chegar ao nitro-5 | seção «nitro-5», acima |
| Ouvir e olhar o giro nas provas do aparelho | Com quem coordena, depois do bloco integrado | D1 a D8, P3 a P7, T2-1 a T2-9 |

**Escolhas em que o código já tomou um lado** (ela confirma ou troca; a troca é pequena em todas):

| a escolha | o lado de hoje | item |
|---|---|---|
| Os pontos de fábrica da `forte` | `50,58:65,64:85,70:100` no `pwm` (65% com o desktop em repouso a 62 °C) e `45,50:60,60:80,70:90,78:100` no `nbfc` | 1 |
| Sinal trocado: onde fica o canal que não mostra a rotação | No meio da escala (128 de 255) | 2 |
| O módulo do chip é recarregado com a curva no ar | Devolve o instantâneo (255 no desktop) e recusa a curva até o reinício | 3 |
| O que rearma uma curva recusada | O próximo boot, ou um valor diferente numa das seis chaves; repetir o mesmo valor não rearma | 4 |
| O texto da decisão 75, mudado em quatro pontos | Está escrito; ela lê antes de integrar, se quiser | 5 |
| Dois campos novos no painel, um deles para a máscara do Acer | Aparecem na página | 7 |
| Canal que não aceita o valor escrito | Só um aviso no diário, sem recusa | 11 |
| O applet 0.5.3 não conhece a `forte` | Fica como está; a tela é outro bloco | 1 |

**Para saber, sem escolha:** itens 6, 8, 9, 10, 12, 13 e 14.

### Os itens

1. **A `forte` entrou, mas não entra sozinha nas máquinas de hoje: falta um gesto dela.** O padrão do exemplo e do
   código passou a ser Desempenho `forte`, nos dois tipos. Só que o `meow.conf` de cada máquina já tem
   `ENERGIA_CURVA_DESEMPENHO="original"` escrito desde 17/12 (o `migrar_conf.py` só acrescenta chave que falta,
   nunca troca valor), e chave escrita vale. Para o Desempenho ganhar a forte: `meow ventoinhas desempenho forte`,
   uma vez no desktop e uma no portátil, depois do mapa. No nitro-5 nada muda enquanto o André não rodar o mesmo.
   Se ela preferir que o assistente `criar` faça esse gesto, é pedido para a Tarefa 3.
   **Os pontos de fábrica da forte são proposta, a validar por ela:**
   - `pwm`: `50,58:65,64:85,70:100` (piso de 50%; 65% aos 58 °C; 85% aos 64; 100% aos 70, cinco graus antes da
     moderada). No desktop de hoje, que descansa perto de 62 °C, isso dá 65% em repouso.
   - `nbfc`: `45,50:60,60:80,70:90,78:100` (100% aos 78 °C; a moderada chega aos 82).
   As duas ficam acima da moderada em todo o trecho (preso por teste). Para trocar:
   `meow ventoinhas pontos forte <pontos>`.
   **O applet Modo performance 0.5.3 só conhece `original`, `moderada` e `silenciosa`.** Com a forte escolhida, o
   `estado` passa a dizer `ventoinha_desempenho=forte`, valor que a tela de hoje não tem. A tela é fora do bloco:
   até o applet ganhar a quarta opção, a forte se escolhe pelo `meow ventoinhas` ou pelo painel.
   **Três asserções antigas do `tests/energia.sh` mudaram de sentido** por causa do padrão novo: o teste
   «desempenho fica com a curva da própria máquina» agora escreve `original` na chave; o `estado` mostra três linhas
   `curva_`; o exemplo é cobrado com `forte` no Desempenho.
2. **Sinal trocado, canal sem tacômetro.** O canal com tacômetro fica no valor de mais giro, conferido. O canal sem
   tacômetro (o hub do gabinete) fica em 128 de 255, o meio da escala, que dá giro médio nas duas polaridades. As
   alternativas eram devolver o instantâneo (255, que invertido vira o mínimo) ou copiar o veredito do canal
   vizinho sem conferir. Ela valida o meio?
   **A conferência dura 40 s e passa por um extremo.** O canal com tacômetro fica 20 s no espelho do instantâneo e
   20 s no instantâneo (no desktop, 0 e 255), e o laço escolhe o de mais giro. Um dos dois é o giro mínimo; se
   o mapa estava certo e foi só a ventoinha que perdeu giro, um dos dois é ventoinha parada por 20 s. É o que a
   regra 7 da Tarefa 2 pede («entre o instantâneo e o espelho dele»). A alternativa é conferir com 40% e 60%,
   que nunca para a ventoinha e distingue menos. **Corrigido na conferência:** se o laço sair no meio desses 40 s
   (a unidade parada, o «Instalar tudo» que a reinicia), todos os canais ficam em 128, e o `ventoinha-devolver`
   repõe 128. Antes ficavam no extremo da vez, que podia ser a ventoinha parada até o reinício.
3. **Chip que muda com o laço de pé.** São dois casos, e o texto de antes só descrevia o segundo.
   - *O módulo é recarregado e o mesmo chip volta em outro número de `hwmonN`* (mesmo nome, mesmo caminho físico,
     mesmos canais): o laço para de comandar, **devolve o instantâneo a esse chip** e a curva fica recusada
     (`controle_ventoinha_recusa=mapa`) até o próximo boot ou uma escolha nova. No desktop o instantâneo é 255.
     Se a recarga inverter a polaridade, como em 12/08, 255 passa a ser o giro mínimo (923 RPM), e fica assim até
     o reinício: com a curva recusada o laço não confere o sinal.
   - *O chip do mapa não está mais em lugar nenhum* (outro nome, outro caminho, canal a mais ou a menos): nada é
     escrito, nem o instantâneo, porque o Meow não escreve em canal que ninguém provou.
   No primeiro caso, as alternativas são não escrever nada (os canais ficam no último giro da curva, sem ninguém
   comandando) ou deixar no meio da escala, como no sinal trocado. Hoje vale o instantâneo, que é o que a regra
   «volta ao `original`» manda. O gesto conhecido que faz isso é o `rmmod` e `modprobe` à mão (T2-3).
4. **O que rearma uma curva recusada.** O próximo boot, ou uma escolha **diferente** em qualquer das seis chaves
   (`ENERGIA_CURVA_*` e `ENERGIA_PONTOS_*`). Repetir `meow ventoinhas equilibrado moderada` com o valor que já estava
   não rearma. A recusa por `sinal` só cai com mapa novo.
5. **O texto da decisão 75** mudou em quatro pontos, com o sim de 26/12 citado ao lado do de 17/12: as duas frases
   propostas, o padrão do Desempenho («`original`; `forte` desde a decisão 77») e «as outras (as duas daqui e a
   `forte` da decisão 77) nascem dela». A dúvida 5 da lista abaixo segue sem resposta dela: se ela quiser ler
   antes de integrar, é esta a hora.
6. **A decisão 77** ganhou uma frase que o texto proposto não tinha, pela resposta 1 dela: «As curvas são três, nos
   dois tipos: a `forte`, que é a do Desempenho…», e a chave `ENERGIA_PONTOS_FORTE` ao lado das outras duas.
7. **Dois campos novos no painel:** «Pontos da curva forte» (`ENERGIA_PONTOS_FORTE`, como os outros dois) e
   «Ventoinhas do Acer pelo kernel» (`ENERGIA_ACER_PWM`), ao lado de «Peças do Acer». Este último é um campo de
   texto para uma máscara de módulo do kernel; a alternativa é deixá-lo fora da tela. É escolha de tela, dela.
8. **O tacômetro só é julgado 20 s depois de cada troca de giro** (e depois de um vizinho mexer no canal). Sem isso,
   a ventoinha parada do notebook seria acusada na partida. O custo: uma ventoinha que trava logo depois de uma
   troca só é percebida 20 s depois.
9. **Saída do teto térmico.** A 15 °C abaixo, a curva retorna pelo degrau dos 100% e desce 30 s por degrau, em vez
   de pular direto para o giro da temperatura.
10. **O desinstalador passou a chamar `ventoinha-original`.** Antes só o `PONTE_ROOT="nao"` chamava. Efeito a mais:
    desinstalar o Meow agora também devolve a config do NBFC à da máquina (nitro-5).
11. **Canal que não aceita o valor escrito** vira só um aviso no diário da unidade, não recusa. Ela quer que isso
    devolva o original e acuse no `aplicar`, como as outras redes?
12. **O sensor de temperatura sai do ar** (o hwmon dele some, não só a leitura vem vazia). Corrigido na
    conferência: o laço devolve o instantâneo na mesma volta e recusa a curva, e a saída do laço e o
    `ventoinha-devolver` também devolvem. Antes o canal ficava no último giro da curva até o reinício, porque
    devolver pedia o mapa inteiro e ele já não valia sem a fonte. Enquanto o sensor não volta, o mapa não vale
    para comandar: o `estado` para de falar de ventoinha e o bloco some do applet. Efeito a mais: o
    `ventoinha-devolver` e o `ventoinha-original` passam a devolver o instantâneo também com um mapa cujas fontes
    não valem, desde que o chip e os canais sejam os do mapa.
13. **O limite da temperatura é o do mapa de cada máquina,** não 90 fixo. Estava certo no código e sem prova: as
    três contas (os 100% dos pontos até 10 °C antes, os 100% do calor a 5 °C, o retorno 15 °C abaixo) podiam
    passar a usar 90 sem nenhum teste reprovar. Agora há prova com limite 100, que é o caso provável do portátil:
    lá os pontos dela podem pôr os 100% até 90 °C, o calor força os 100% a 95 °C e a curva retorna a 80 °C.
    Qual limite o mapa grava (o `tempN_crit` da fonte; sem ele, 90) é da Tarefa 3.
14. **A unidade pode subir antes do chip** (T2-9). Se o hwmon aparecer depois de a unidade subir no boot, o laço
    sai sem erro e o boot fica sem curva, sem nada acusar. Não foi medido em aparelho nenhum. O laço do turbo
    nasce do mesmo molde e sai do mesmo jeito quando não acha o `k10temp`; se ele está de pé depois do boot do
    desktop (`systemctl is-active meowsystem-energia-turbo`), é sinal de que a ordem serve lá, e isso também não
    foi conferido neste bloco. Fica para o primeiro reinício de cada máquina com o mapa feito.

### Item 14 medido por quem coordena (26/12, 04h50) e a cura que falta

Só leitura, no boot de hoje de cada máquina:

| máquina | o chip aparece | a unidade sobe | folga |
|---|---|---|---|
| MeowSystem | `it87` aos 6,87 s (carregado por `/etc/modules-load.d/it87-aurora.conf`) | o laço do turbo, do mesmo molde, aos 10,6 s e está `active` | 3,7 s |
| Meow-portatil | `acer_wmi` aos 4,64 s | `multi-user.target` aos 13,3 s | 8,7 s |

A ordem serve nas duas hoje, mas é corrida com folga de segundos, não garantia. **Cura na origem, para a
leitura final (ou o conferente da Tarefa 3, quem ler isto primeiro):** com o mapa feito e o chip ausente, o laço
não sai calado com sucesso; sai com erro e mensagem no diário, para o `Restart=on-failure` (30 s) tentar de novo,
e o `estado` diz «mapa feito, chip ausente». Sem mapa, segue saindo em silêncio e com sucesso (máquina que não
usa o tipo). Prova que morde: com mapa e sem o hwmon de mentira, rc diferente de 0 e nenhum canal escrito; o
hwmon aparece, a rodada seguinte assume. Com isso o T2-9 deixa de ser «olhar depois de cada reinício».

**Feita na conferência da Tarefa 3 (26/12),** com essa prova (seção 32 do `tests/energia-ventoinha.sh`) e mais
duas coisas que o texto acima não pedia: o sensor de temperatura do mapa ausente é tratado como o chip ausente, e
a unidade desiste depois de dez tentativas em dez minutos. O detalhe está no item 22 da seção da Tarefa 3; o que
se olha no aparelho, uma vez só, é o T3-12. O T2-9 fica valendo só como a descrição do que acontecia antes.

## O que só depende dela, saído da Tarefa 3 (26/12)

A Tarefa 3 (o assistente `meow ventoinhas criar` e o `meow ventoinhas esquecer`) está escrita e provada num `/sys`
de mentira. **Nenhuma ventoinha de verdade foi tocada.** Esta seção diz o que só ela faz, o que o código decidiu
por ela e pode ser trocado, e o que se confere no aparelho.

### Em uma página

**Gestos que só ela faz, na ordem:**

| # | o quê | quando | por quê |
|---|---|---|---|
| 1 | Olhar o cabo da bomba com o PC desligado (D0) | Antes de qualquer `criar` no desktop | O assistente baixa o giro de cada canal que ela mandar provar por 20 s. Enquanto ninguém souber se o `pwm1` (CPU_FAN) alimenta a bomba, a resposta certa no `pwm1` é **pular** (Enter) |
| 2 | «Instalar tudo», com a senha | Antes do primeiro `criar` em cada máquina | A ponte root ganhou quatro verbos e a regra do sudo mudou; trocar a ponte pede a senha. Sem isso o `criar` mostra o que achou e para com «a ponte instalada é de antes do assistente» |
| 3 | `meow ventoinhas criar`, com a máquina parada e sem jogo | Depois do 1 e do 2 | É ela que responde: provar este canal ou pular, o que mudou de som, se é bomba, e os pontos. Cada canal provado leva uns 40 s (20 s parado, para a rotação assentar, e 20 s no valor de teste); no desktop, com os quatro canais, são uns 5 minutos de provas e perguntas, e mais dez da prova da curva |
| 4 | «Instalar tudo» de novo, e ele pede a senha outra vez | Depois de um `criar` que passou | A unidade do laço só entra onde o mapa já vale. O `criar` grava o mapa; quem instala e liga a unidade é o install. Desde a leitura final, é também ele que levanta a unidade que estiver instalada e parada (item 24) |
| 5 | `meow ventoinhas desempenho forte` | Depois do 4, uma vez no desktop e uma no portátil | Vem da Tarefa 2 e segue sendo dela: o assistente **não** troca a curva de perfil nenhum |

**As perguntas que o assistente faz, e o que cada resposta causa:**

| pergunta | resposta | o que acontece |
|---|---|---|
| «provar o pwmN agora?» | `s` | O assistente espera 20 s sem mexer em nada, para a rotação assentar, põe o canal num valor da faixa do meio por 20 s e o devolve ao valor e ao modo de antes |
| | Enter | O canal é pulado: nunca é escrito, entra no mapa como não provado e não recebe curva |
| «o que mudou de som ou de giro?» (só quando nenhum tacômetro acompanhou) | `b` (baixou) ou `a` (aumentou) | O canal vira canal de curva, e **o sinal dele sai desta resposta** (ver a escolha 2) |
| | `n` (nada), Enter (não sei) ou qualquer outra coisa, **inclusive `s`** | Não provado, sem curva. Aqui `s` não é resposta, de propósito: nas perguntas de antes e de depois `s` é «sim» (ver a escolha 11) |
| «o pwmN alimenta uma bomba?» | `s` | Papel bomba: o Meow nunca mais escreve nele |
| | `n` | Canal de curva |
| | Enter (não sei) | Não provado, sem curva |
| «forte [pontos]:», «moderada», «silenciosa» | Enter | Mantém os pontos |
| | pontos novos | Conferidos na hora; recusados, pergunta de novo (até três vezes). Só vão para o `meow.conf` se os dez minutos passarem |

**Escolhas em que o código já tomou um lado** (ela confirma ou troca; de 1 a 10 o número é o do item abaixo, e
as três últimas, que nasceram na conferência, dizem o item delas):

| # | a escolha | o lado de hoje | a alternativa |
|---|---|---|---|
| 1 | A ponte ganhou **quatro** verbos, não três | `ventoinha-provar`, `ventoinha-gravar`, `ventoinha-esquecer` e `ventoinha-ensaiar` (os dez minutos) | Sem o quarto não há como pôr a curva no ar sem gravar chave: a prova precisa de root |
| 2 | Canal sem tacômetro (o hub do gabinete) | O sinal vem do que ela ouviu: «baixou» ou «aumentou» | Canal sem tacômetro nunca recebe curva |
| 3 | Dez minutos reprovados, ou Ctrl+C | Original, nenhuma chave gravada **e o mapa apagado** | Manter o mapa (o texto da tarefa só fala das chaves) |
| 4 | Qual curva fica no ar nos dez minutos | A silenciosa, com os pontos que ela acabou de dar | A do perfil em vigor |
| 5 | Pergunta antes de cada canal | Sim, com pular no Enter | Uma pergunta só no começo, para todos |
| 6 | Canal que está no automático (o portátil) | Prova em dois valores do meio, 102 e 153, 20 s cada, sem a espera de antes (o primeiro valor já faz as vezes dela) | Um valor só, como nos canais em manual |
| 7 | Canal em manual cujo valor de hoje deixa a ventoinha parada | Não vira canal de curva | Aceitar |
| 8 | De onde vem a temperatura | O sensor da CPU; em notebook, também os do chip dos canais | Só a CPU |
| 9 | A prova pede menos de 60 °C | Recusa a 60 °C ou mais | Outro número. **O desktop leu 62 °C nas duas medidas de 25/12** |
| 10 | Quem não sabe se é bomba | Não provado | Tratar como ventoinha |
| 11 | As letras da pergunta do ouvido | `b` (baixou) e `a` (aumentou); `s` não vale (trocado na conferência, item 19) | Voltar ao `s` de «subiu», ou pedir a palavra inteira |
| 12 | Quanto dura a prova de um canal | 40 s: 20 s parado antes de medir e 20 s no valor de teste (a espera entrou na conferência, item 18) | Sem a espera, 20 s, com o risco do item 18 |
| 13 | Quantas vezes a unidade tenta subir quando o chip não aparece | Dez vezes, de 30 em 30 s; depois fica parada até o próximo reinício ou «Instalar tudo» (item 22) | Tentar para sempre |

**Para saber, sem escolha:** itens 11 a 17, 20, 21, 23 e 24.

**O que a conferência da Tarefa 3 mudou (26/12):** dois defeitos do assistente curados (itens 18 e 19), a cura do
item 14 da Tarefa 2, que estava por fazer (item 22), e três textos do assistente que diziam o que não era
(itens 20 e 21). O item 23 junta o que a conferência viu e deixou como está.

### Os itens

1. **O quarto verbo.** A tarefa listava três verbos na ponte e pedia, no passo 7, dez minutos com «a curva nova no
   ar» antes de gravar qualquer chave. Curva no ar é escrita em `pwm`, que só o root faz, e a unidade do laço ainda
   nem está instalada na primeira vez. Entrou `ventoinha-ensaiar`: recebe por stdin a curva (`forte`, `moderada` ou
   `silenciosa`) e os pontos, conferidos por lista na ponte e de novo no `energia.sh`, e roda o mesmo laço da
   unidade em primeiro plano. A regra do sudo ganhou quatro linhas, sem curinga. Se ela não quiser o quarto verbo,
   os dez minutos saem do assistente.
2. **O sinal do canal sem tacômetro vem do ouvido dela.** No desktop, `pwm2` e `pwm3` não têm rotação para ler
   (o hub de 2 fios). A prova baixa o valor de 255 para 140; se ela responde «baixou», o canal entra com sinal
   normal; «aumentou», invertido (o rótulo que vai à ponte continua `subiu`). Por isso a lista do
   `ventoinha-gravar` é `ventoinha|bomba|nada|baixou|subiu`, e não só os três rótulos da tarefa. **O risco:** resposta trocada dá curva ao contrário nas ventoinhas do gabinete
   (mais calor, menos giro), e não há tacômetro que acuse; a ventoinha da CPU, que tem tacômetro, não é afetada.
   Se ela preferir não correr esse risco, a troca é pequena: canal sem tacômetro fica sempre não provado, e as
   ventoinhas do gabinete seguem fixas como hoje.
3. **Prova de dez minutos que não passa apaga o mapa.** A tarefa diz «`original`, e nenhuma chave gravada». Com o
   mapa mantido, numa máquina em que a unidade já está de pé, a curva do perfil entraria sozinha no próximo
   `aplicar` (até dez minutos depois), e o «original» não duraria. Por isso o assistente chama o esquecer: a máquina
   fica como estava antes do `criar`. O custo: quem refazia um mapa que funcionava e deu Ctrl+C no fim perde o mapa
   antigo e repete as provas. Se o assistente for morto com `kill -9` no meio dos dez minutos, a prova segue até o
   fim, devolve os canais e o mapa fica, sem chave gravada.
4. **Os dez minutos giram a silenciosa.** É a de giro mais baixo (piso de 40%), a que mais pede do tacômetro: se a
   ventoinha segura 40% por dez minutos, segura as outras. Os pontos novos da forte e da moderada são conferidos
   na forma (piso, 100% a tempo), mas não giram na prova.
5. **Pular canal.** O assistente pergunta antes de cada um. É o que deixa criar o mapa do desktop sem tocar no
   `pwm1` enquanto a bomba não foi conferida. Sem resposta (Enter, ou o prazo de 5 minutos), pula.
6. **Canal no automático prova em dois valores.** No portátil os canais nascem em `pwmN_enable` 2 e o firmware
   gira por conta própria: comparar «o automático» com o valor de teste daria o sinal errado. A prova põe 102,
   espera 20 s, põe 153, espera 20 s, e compara um com o outro. São 40 s por canal, os mesmos 40 s do canal em
   manual depois da conferência (item 18), só que divididos de outro jeito.
   Canal no automático **e** sem tacômetro não se prova nem de ouvido.
7. **Ventoinha parada no valor de hoje.** Se um canal em manual está num valor em que o tacômetro dele lê menos de
   200 RPM, esse valor seria o «original» para onde toda falha volta. O assistente avisa e o canal fica não
   provado.
8. **As fontes de temperatura e o limite.** A fonte é o `temp1` do sensor da CPU (`k10temp`, `zenpower` ou
   `coretemp`). Em notebook entram também as temperaturas do chip dos canais que leem entre 15 e 110 °C, porque a
   mesma ventoinha esfria a placa de vídeo; sem sensor de CPU, valem as do chip. O limite é o menor `tempN_crit`
   das fontes que estiver entre 60 e 115 °C; sem nenhum, 90. No desktop isso dá o `k10temp` e limite 90 (100% a
   85 °C); no portátil, provavelmente o `coretemp` com limite 100. O assistente mostra as fontes e a leitura de
   cada uma antes de provar: **vale olhar se alguma é um sensor parado ou absurdo.**
9. **Os 60 °C.** A prova de canal é recusada com qualquer fonte em 60 °C ou mais (regra da tarefa). O desktop leu
   62 °C nas duas medidas de 25/12, com ela usando. Se parado ele não baixar de 60 °C, o `criar` não começa, e o
   número (`PROVA_QUENTE`) é decisão dela. Os dez minutos não têm essa condição.
10. **«Não sei se é bomba» não vira ventoinha.** Vale para o desktop de hoje: Enter na pergunta da bomba deixa o
    canal não provado.
11. **O valor de teste.** O primeiro de 140, 115, 153 e 102 que ficar a 25 ou mais do valor de hoje: de 255 vai a
    140 (55%), como o D1 espera. Nunca zero, nunca um extremo, preso por teste.
12. **Qual chip.** O hwmon com mais canais `pwm`, fora os de placa de vídeo (`amdgpu`, `radeon`, `nouveau`,
    `nvidia`, `i915`, `xe`). Máquina com dois chips de `pwm` tem só um mapeado.
13. **Refazer um mapa que venceu por sinal trocado.** O canal está no valor seguro que o laço deixou, não no
    original. A prova o devolve a esse valor seguro, e o mapa novo herda o instantâneo do mapa antigo (255 no
    desktop).
14. **Mapa novo apaga a recusa de antes.** Gravar um mapa conta como «um `meow ventoinhas` novo»: a curva recusada
    por tacômetro ou temperatura neste boot volta a valer.
15. **Prova que morre.** Ctrl+C ou a ponte parando devolvem o canal na hora. Com `kill -9` o canal fica no valor
    de teste (sempre da faixa do meio) e o valor de antes fica escrito em
    `/run/meowsystem-ventoinha-provas/pendente`; o próximo `criar` ou `esquecer` o devolve, e o reinício também.
16. **Onde o NBFC comanda (nitro-5),** o `criar` só explica em duas linhas e não chama a ponte. Sem `pwm` e sem
    NBFC (o portátil de hoje, antes do `force_caps`), explica e sai com o código 3.
17. **Os textos de decisão.** A decisão 77 dizia só «20 s», que é o tempo no valor de teste (a prova inteira de um
    canal leva 40). A leitura final trocou por «20 s nele depois de 20 s parado para a rotação assentar (o canal
    que está no automático passa por dois valores do meio, 20 s em cada)», com duas `cobre 77` novas, e é ela
    quem valida a frase. A decisão segue sem citar os dez minutos nem o `esquecer`. A `docs/FRONTEIRA.md` mudou
    em dois pontos, fora da lista de arquivos da tarefa: a linha da decisão 77 ganhou
    `/run/meowsystem-ventoinha-provas` e a escrita dos segundos da prova, e a lista de verbos da ponte ganhou os
    quatro. Se ela quiser a frase nova na 77, é uma linha. O `tests/decisoes.sh` ganhou na conferência três
    `cobre 77` para o assistente (os 60 °C, a faixa do meio e a lista de rótulos da ponte); antes não tinha
    nenhuma.
18. **Duas provas seguidas davam mapa errado (curado na conferência).** A prova lia a rotação «de antes» no
    instante em que começava. No desktop, a ventoinha leva de 15 a 20 s para voltar ao giro depois de cada prova
    (medida de 12/08); quem respondesse às perguntas em menos de uns 5 s começava a prova do `pwm2` com o `fan1`
    ainda subindo de volta. O assistente lia essa subida como resposta ao `pwm2` e gravava «o pwm2 comanda o
    fan1, com sinal invertido»: o hub do gabinete com a curva ao contrário e amarrado ao tacômetro errado.
    Medido no `/sys` de mentira com uma ventoinha que demora meio segundo a acompanhar: saía
    `veredito=pwm2 fan1_input invertido`. **A cura:** todo canal em manual espera 20 s parado antes de a prova ler a
    rotação de antes; a trava contra duas provas ao mesmo tempo já vale durante essa espera, e Ctrl+C nela não
    escreve nada. O custo é a prova de um canal passar de 20 s para 40 s. A mesma espera cobre a prova que começa
    logo depois de uma prova interrompida ou de o Meow devolver um canal preso no giro da curva.
19. **O `s` da pergunta do ouvido (curado na conferência).** A pergunta «o que mudou de som ou de giro?» aceitava
    `s` como «subiu», e as perguntas de antes e de depois dela aceitam `s` como «sim». Um `s` de «sim, mudou»
    gravava o canal do hub com sinal invertido, e é justamente o canal que não tem tacômetro para acusar o erro.
    Agora as letras são `b` (baixou) e `a` (aumentou); a palavra `subiu` continua valendo; `s` e qualquer outra
    resposta deixam o canal não provado, e a saída diz isso. **É escolha dela** (escolha 11): se preferir outras
    letras, ou a palavra inteira, é uma linha do `scripts/meow`.
20. **Esquecer um mapa que venceu por sinal trocado.** Com a recusa por sinal de pé, o `esquecer` não põe os
    canais no valor de antes do Meow: deixa-os no valor seguro em que o laço os deixou (o de mais giro,
    conferido no tacômetro; o meio da escala no canal sem tacômetro), porque o valor de antes podia ser o giro
    mínimo com a polaridade trocada. Está certo, mas a saída dizia «canais no original da máquina». Agora diz que
    o sinal tinha vencido e que os canais ficam como estão até o reinício.
21. **Refazer o mapa de uma máquina que já tem curva no ar.** A prova de canal é recusada com curva no ar (regra da
    tarefa), e depois do passo 4 essa é a situação normal: o `criar` para no primeiro canal que ela mandar provar.
    A saída agora diz o caminho: o `meow ventoinhas esquecer` devolve o original e apaga o mapa de hoje, e o
    `criar` recomeça do zero. E quem roda o `criar` só para olhar, pulando todos os canais, lia «a máquina segue
    sem curva» mesmo com o mapa de antes valendo; agora lê que o mapa de antes continua valendo.
22. **A cura do item 14 da Tarefa 2 foi feita na conferência.** Com o mapa feito e o chip (ou um sensor de
    temperatura do mapa) ainda sem aparecer no kernel, o laço não sai mais calado e com sucesso: sai com erro e
    uma linha no diário («há mapa provado e o chip it8620 não apareceu no kernel»), a unidade tenta de novo a cada
    30 s, e o `estado` ganha a linha `controle_ventoinha_falta=chip` (ou `=sensor`), que o applet não lê. Sem mapa,
    o laço segue saindo em silêncio. Para o chip que nunca vem (o módulo dele não carrega mais), a unidade
    desiste depois de dez tentativas em dez minutos, em vez de escrever no diário de 30 em 30 s para sempre; o
    próximo «Instalar tudo» a tira, porque o mapa não vale mais ali. Esse limite (escolha 13) não estava no texto
    da cura: é da conferência. **Corrigido na leitura final:** o exemplo que estava aqui, o portátil reiniciado
    sem o `force_caps`, não é este caso. Lá o chip `acer` continua no kernel, só sem os canais `pwm`: o mapa
    deixa de valer, o laço sai calado e com sucesso, a unidade fica parada sem tentar de novo, e o `estado` não
    diz nada de ventoinha (preso por teste, na seção 32).
24. **A unidade instalada e parada (curado na leitura final).** A unidade ficava habilitada e com o laço morto
    em dois casos: o mapa foi esquecido, a máquina reiniciou (sem mapa o laço sai calado no boot) e o `criar` fez
    um mapa novo depois; ou a unidade desistiu de esperar o chip e ele apareceu mais tarde. Nos dois, o «Instalar
    tudo» achava a unidade igual e habilitada, dizia que nada tinha mudado e não a levantava: a curva só entrava
    no reinício seguinte, e o `meow ventoinhas` dizia «no ar: original» até lá. Agora a etapa da ponte também
    pergunta se a unidade está de pé onde o mapa vale; se não está, limpa a contagem de tentativas
    (`reset-failed`) e a levanta. A passada seguinte volta a não escrever nada.
23. **Visto na conferência e deixado como está** (nenhum pede gesto dela agora):
    - *O terminal fechado, ou o assistente morto, no meio dos dez minutos.* A prova para e devolve os canais, mas
      ninguém chama o esquecer: o mapa fica valendo sem ter passado pelos dez minutos, e onde a unidade já está de
      pé a curva do perfil entra no próximo `aplicar`. As redes do laço continuam valendo. Só importa se ela
      confirmar a escolha 3 (prova reprovada apaga o mapa); aí o certo é o próprio root apagar.
    - *Canal pulado ao refazer um mapa vencido por sinal.* Ele entra no mapa novo como não provado e fica no
      valor seguro (128 de 255 no hub) até o reinício, porque ninguém mais escreve nele.
    - *O perfil troca no meio de uma prova de canal* (a tomada sai, por exemplo), numa máquina que já tem mapa e
      unidade: o `aplicar` pode pôr a curva no ar durante os 40 s, e o veredito daquele canal não é de confiança.
      Na primeira vez que se cria o mapa isso não acontece, porque ainda não há mapa para o `aplicar` usar.
    - *A rotação mexida por outra coisa logo antes do `criar`* está coberta pela espera de 20 s do item 18. O que
      muda a rotação **durante** os 20 s de teste (um jogo abrindo, o firmware do portátil acelerando a outra
      ventoinha) pode dar veredito errado: por isso a máquina parada.
    - *Dois canais amarrados ao mesmo tacômetro* não são recusados pelo mapa. Depois do item 18 só acontece se a
      máquina for assim de verdade (um cabo Y).
    - *A prova `tests/energia-ventoinha.sh` depende de tempo:* a ventoinha de mentira responde por sondagem, com
      folga de décimos de segundo. Na conferência ela rodou verde todas as vezes sem mutação, duas delas com
      outras 15 cópias rodando ao mesmo tempo no notebook; numa dessas rodadas, um caso da Tarefa 2 («o hwmon de
      uma fonte some com o laço de pé») reprovou uma vez numa cópia cuja mutação não tocava nele. É sinal de
      que, com a máquina muito carregada, um caso pode reprovar sem defeito; rodar de novo tira a dúvida.

### O que a Tarefa 3 deixou para o aparelho

Nada disto foi rodado. Quem roda é quem coordena, com ela; os gestos dela são os da tabela acima.

| # | máquina | o que | esperado | desfaz |
|---|---|---|---|---|
| T3-1 | as duas | «Instalar tudo» antes do primeiro `criar` | Pede a senha (a ponte e a regra mudaram); depois, `/usr/local/lib/meowsystem/ponte_root.sh ajuda` (sem sudo, só lê) lista os quatro verbos `ventoinha-*` | |
| T3-2 | desktop | `meow ventoinhas criar` só para ler: responder Enter em todos | Mostra classe `desktop`, chip `it8620`, limite 90, a temperatura do `k10temp`, `pwm1` a `pwm4` com valor e modo, `fan1` e `fan2`; pula os quatro e termina com «nenhum canal ficou provado»; nenhum `pwm` muda | Nada foi escrito |
| T3-3 | desktop | A temperatura parada, sem jogo | Abaixo de 60 °C. Se não baixar, o item 9 | |
| T3-4 | desktop | Depois do D0: `s` no `pwm1` (é o D1) | Nos primeiros 20 s nada muda (a rotação assenta); depois o `pwm1` vai de 255 a 140 por 20 s e volta a 255; a saída diz `fan1` de cerca de 2.300 para cerca de 1.600 RPM, «caiu», sinal normal. Ela diz se o som que mudou foi o do radiador | O próprio assistente devolve; reinício |
| T3-5 | desktop | `s` no `pwm2` e no `pwm3` (é o D2), **respondendo depressa** às perguntas entre um canal e outro | Nenhum tacômetro acompanha: a linha do `fan1` tem de dizer «nada» nas duas provas. Se disser «subiu» e o assistente falar em «comanda o fan1», a espera de 20 s não bastou para esta ventoinha (item 18) e o número (`PROVA_ASSENTA`) sobe. Ela responde `b`, `a` ou `n`. O `pwm4` (modo 0) prova em dois valores e fica não provado | Idem |
| T3-6 | desktop | Ctrl+C no meio de um canal, uma vez nos primeiros 20 s e outra nos 20 s de teste | `cat /sys/class/hwmon/hwmon*/pwm1` segue ou volta a 255 na hora; não sobra `/run/meowsystem-ventoinha-provas/pendente` | |
| T3-7 | desktop | Os dez minutos (é o D3) | Uma linha por minuto com a temperatura, o giro e o `fan1`; com a silenciosa, 40% até 62 °C e 50% acima; termina com «ficou 10 min no ar sem nenhuma rede disparar» e os canais voltam a 255 | Ctrl+C: original, mapa apagado |
| T3-8 | as duas | «Instalar tudo» depois do `criar` | Instala e liga `meowsystem-energia-ventoinha.service`; `meow ventoinhas` diz a curva no ar | `meow ventoinhas esquecer` |
| T3-9 | portátil | Depois do P1 (o `force_caps` no ar): `meow ventoinhas criar` (é o P3) | Os dois canais estão em modo 2: cada prova leva 40 s (102 e depois 153); `fan1` segue o `pwm1` e `fan2` o `pwm2`, sinal normal; ao fim `pwmN_enable` volta a 2 e a rotação volta a variar sozinha. As fontes mostradas: `coretemp` e as do chip `acer`, se ele tiver; limite 100 | Reinício |
| T3-10 | as duas | `meow ventoinhas esquecer` | Canais no valor e no modo de antes, `/var/lib/meowsystem/ventoinha-mapa` some, `meow ventoinhas` não mostra mais nada | `meow ventoinhas criar` |
| T3-11 | as duas | `./tests/todos.sh` (sem `--portatil`) | Verde. No bloco só rodou a `--portatil`, no notebook | |
| T3-12 | as duas | No primeiro reinício com o mapa feito (substitui o olhar a cada reinício do T2-9): `systemctl is-active meowsystem-energia-ventoinha` e `journalctl -b -u meowsystem-energia-ventoinha` | `active`. Se o chip demorou no boot, o diário mostra uma ou mais linhas «há mapa provado e o chip … não apareceu no kernel» e, 30 s depois de cada uma, uma tentativa nova, até a que assume. Se vier `failed`, o chip não apareceu em dez tentativas: `energia.sh estado` diz `controle_ventoinha_falta=chip` e o defeito é do módulo do chip, não da curva | `sudo systemctl start meowsystem-energia-ventoinha` depois de o chip aparecer; ou «Instalar tudo» |
| T3-13 | portátil | Só se o P5 for desfeito sem o `esquecer` (`ENERGIA_ACER_PWM="nao"`, «Instalar tudo», reinício): `systemctl is-active meowsystem-energia-ventoinha` e `journalctl -b -u meowsystem-energia-ventoinha` depois do boot | **Corrigido na leitura final.** `inactive`, sem nenhuma linha de erro: o chip `acer` continua no kernel, só sem os canais `pwm`, e para o Meow isso é máquina sem o controle, não chip que demora. O `estado` não fala de ventoinha. Um segundo «Instalar tudo» tira a unidade, porque o mapa não vale mais; o mapa guardado fica até um `meow ventoinhas esquecer`, que aí só o apaga | |

## A leitura final do bloco (26/12)

O ramo foi lido inteiro contra o `master`, como quem vai integrar.

**O que entrega.** As três tarefas cumprem o que este arquivo promete e o que ela respondeu: a `forte` nos dois
tipos (nenhum «firme» sobrou no que o bloco tocou), o piso de 40%, o teste do portátil deixado para quem
coordena, e o desktop sem mapa. A decisão 77 e a linha da FRONTEIRA estão escritas como o texto proposto, com
os acréscimos que as respostas dela e as conferências pediram (a `forte`, a recusa, a pasta das provas, os
quatro verbos da ponte).

**Escrita em ventoinha sem mapa: não há caminho.** Quem escreve em `pwm` é o laço, o devolver e a prova de canal.
O laço e o devolver só andam com o mapa valendo nesta máquina, e só nos canais de papel `ventoinha`. A prova de
canal só roda pelo verbo `ventoinha-provar` da ponte, com o canal pedido. **No `pwm1` do desktop, a única
escrita possível antes de ela olhar a bomba é ela mesma responder `s` em «provar o pwm1 agora?»;** Enter pula, e
canal pulado entra no mapa como não provado e nunca é escrito.

**O instalador.** A segunda passada não escreve, com mapa e sem mapa (preso no `tests/ponte-reparo.sh`). Achado e
curado: a unidade instalada e parada, que o «Instalar tudo» não levantava (item 24 da seção da Tarefa 3).

**Corrigido no texto deste arquivo:** o T3-13 e o exemplo do item 22, que diziam `failed` com dez linhas no
portátil sem o `force_caps`; lá o laço sai calado.

**A suíte inteira, uma vez, no notebook (`./tests/todos.sh`, com COSMIC, 1.337 s):** 198 provas, 193 verdes,
3 puladas e 2 vermelhas. As 160 portáteis passaram todas, com as deste bloco (`energia.sh`, `energia-turbo.sh`,
`energia-ventoinha.sh`, `ponte-reparo.sh`, `ponte-so-reserva.sh`, `decisoes.sh`, `deb.sh`, `app.sh`). As duas
vermelhas são provas da máquina que o bloco não toca:
- `soberana-pagina.py`: o navegador de teste estourou os 30 s de uma recarga de página, com dez provas rodando
  ao mesmo tempo. Rodada sozinha logo depois (`./tests/todos.sh --so=soberana-pagina.py`), passou em 42 s.
- `palco.sh`: «a sonda não leu a sessão dela (wayland-1)». Rodada sozinha, reprova igual, na primeira linha: do
  serviço da casa a prova não enxerga a sessão gráfica do notebook. Não foi rodada na bancada dela.
Puladas: `graficos-fonte-real.sh`, `dock-fonte-real.sh` e `area-os.sh`. No desktop a suíte não rodou.

**Visto e deixado como está** (os quatro últimos pela leitura do código, sem prova rodada; nenhum pede gesto
dela, e ficam para quem coordena decidir):
- O `meow ventoinhas`, sem argumento, não mostra a curva recusada nem o chip que falta; quem mostra é o
  `energia.sh estado` (`controle_ventoinha_recusa=`, `controle_ventoinha_falta=`) e o `aplicar`, que acusa.
- O laço sabe que o mapa foi refeito pela data do arquivo. Se o relógio da máquina estiver atrás da data do
  mapa (a bateria da placa zerada e o mapa gravado minutos antes de uma queda de luz), o laço relê o mapa a cada
  volta e os canais vão e voltam do original de 2 em 2 s até o relógio acertar pela rede.
- Nos 40 s em que o laço confere um sinal trocado ele não olha de novo se o chip é o do mapa. Só importa se
  outro módulo de ventoinha for carregado nesses 40 s.
- Se os dez minutos do `criar` acusarem sinal trocado, o `esquecer` que vem em seguida devolve o valor de antes,
  e não o valor seguro que o laço tinha escolhido.
- No portátil, com as duas ventoinhas no automático, a que não está em prova pode acelerar sozinha durante os
  40 s e ser lida como a resposta do canal. O roteiro manda conferir o veredito na tela.

## O que está em voo (conferido em 26/12)

`git worktree list` mostra três árvores além do `master` (`36a2d32`). Nenhuma tem alteração por commitar.

| árvore | branch | em relação ao `master` | toca os arquivos deste bloco? |
|---|---|---|---|
| `MeowSystem-papel` | `papel-solta-a-memoria` | 0 à frente, 7 atrás: já está no `master` | Não |
| `MeowSystem-vigia` | `vigia-steam-barato` | 0 à frente, 56 atrás: já está no `master` | Não |
| `.worktrees/turbo-2412` | `turbo-2412` | 1 à frente (`edcd6c9`), 5 atrás | **Sim**: `scripts/energia.sh`, `tests/energia.sh`, `install.sh`, `scripts/meow`, `docs/DECISOES.md`, `docs/FRONTEIRA.md`, `tests/decisoes.sh`, `tests/ponte-reparo.sh`, `tests/ponte-so-reserva.sh`, `meow.conf.exemplo` |

O `edcd6c9` tem o mesmo título do `5cca930` do `master` («o turbo do Ryzen 7 5800X entra à medida que a máquina
pede»), mas não é o mesmo patch: o `master` está à frente nesses arquivos (o `a6738fe` e o `3c3747b` vieram depois).
É resto de um bloco já integrado, não voo. **Não se parte dela.** O bloco novo nasce do `master`, numa árvore
própria; apagar a `turbo-2412` é de quem coordena.

## Fora deste bloco

- A tela do assistente e dos pontos no applet: é escolha de desenho dela. O applet 0.5.3 segue servindo sem mudar.
- Linuwu-Sense, e qualquer guia para achar registrador de EC.
- Mandar ao kernel a entrada do ANV15-52 (como fizeram com o ANV15-51); quando ela chegar, a chave `ENERGIA_ACER_PWM`
  deixa de ser precisa.
- Do lado do Andromeda nada muda: o `aurora-fan-ultra` segue como está e é o `original` do desktop.
- A ventoinha da placa de vídeo.

## Como se prova o bloco

- `./tests/todos.sh --portatil` e `./tests/todos.sh`, verdes, com `tests/energia-ventoinha.sh` no runner.
- `tests/decisoes.sh` com as `cobre 77`.
- Cada rede com a sua mutação escrita no commit.
- No aparelho, a seção acima, por quem coordena, com ela.

## Dúvidas que só ela responde

A lista é a de quando a tarefa foi escrita. O estado de cada uma, conferido em 26/12 depois da Tarefa 3, vem em
negrito no fim da linha. As escolhas que nasceram do código estão nas duas seções «O que só depende dela».

1. **Desktop:** onde termina o cabo da bomba (D0). Decide se o desktop ganha curva. **Aberta: ela vai olhar com o
   PC desligado; até lá, no `criar`, o `pwm1` se pula.**
2. **Desktop:** o perfil Desempenho segue em 100% fixo (`original`, o pedido dela de 12/08) e a curva entra só no
   Equilibrado e na Economia. É o padrão proposto; confirma? **Respondida em 26/12: não; o Desempenho ganha a
   curva `forte`. Falta só o gesto `meow ventoinhas desempenho forte` em cada máquina.**
3. **Portátil:** aceita o teste do `force_caps` (P1), sabendo que a máscara foi derivada do código e que, se não
   acertar, o portátil fica sem curva? **Respondida em 26/12: sim; o P0 e o P1 rodaram às 00h42 e a máscara
   serve.**
4. **Portátil:** a linha com `force_caps` no `modprobe.d` fica permanente depois da prova (P5)? **Aberta: é
   pergunta para depois do P3 e do P4.**
5. **O texto da decisão 75** muda em duas frases. O sim de 26/12 cobre, ou ela quer ler antes? **Aberta, e o
   texto acabou mudando em quatro pontos (item 5 da seção da Tarefa 2).**
6. **O piso de 40%** (cerca de 1.350 RPM no desktop) e os **dez minutos** de prova são proposta: ela quer mais
   silêncio que isso? **O piso foi aceito em 26/12. Os dez minutos seguem abertos.**
7. **nitro-5:** os pontos editáveis chegam lá no próximo «Instalar tudo» sem mudar nada. O André é avisado antes?
   **Aberta; e «sem mudar nada» depende da chave `ENERGIA_CURVA_DESEMPENHO` dele (seção «nitro-5»).**
