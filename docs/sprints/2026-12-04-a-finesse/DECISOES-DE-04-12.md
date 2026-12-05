# As decisões dela (04/12/2026, página «Decisões da finesse» e AskUserQuestion)

Ela pediu: falar com ela só por AskUserQuestion.

| ficha | o que ela escolheu |
|---|---|
| `icone-desempenho` | B, a pata com as almofadas acesas («a patinha é maneira demais») |
| `icone-menu-desempenho` | aprovado: notebook, chip e seta com orelhas |
| `icone-wifi` | W1, a cabeça do gato com as três ondas |
| `icones-applets-restantes` | aprovado: desenhar a família e trazer a folha antes de instalar |
| `desenhos-a-mao` | «preciso ver»: mostrar os desenhos à mão dos dois PCs antes de decidir |
| `papel-patinhas`, `papel-telhados`, `papel-janela` | aprovado o retoque proposto |
| `papel-mais-pares` | aprovado: três cenas novas em par |
| `papel-corvo` | sem veredito, texto «estranho»: redesenhar e mostrar antes |
| `papel-camposanto` | sem resposta |
| `papel-nave`, `papel-portao`, `papel-filigrana` | aprovado o retoque proposto |
| `papeis-prontos` | aprovado: os outros 13 do Dracula ficam como estão |
| `anim-painel` | aprovado |
| `anim-cosmic` | aprovado, os três níveis (curva, nascer e sumir, dock), «estilo o que temos no macOS» |
| `agents-gsd` | aceitar a saída: «deixa só locais nos 3 pcs por enquanto não faço ideia do motivo vejo com ele depois» |
| `os-folga` | a Aurora aceita a folga (o OS segue com folga no nome) |
| `atualiza-pula-topo` | aprovado |
| `saidas-que-dizem` | aprovado |
| `install-poda-disco` | aprovado |
| `forma-de-hoje` | aprovado (a mudança das 10h era de propósito); ela não escreveu o que queria: perguntar |
| `vizinhos` | aprovado, os quatro pares como propostos |
| `legado-pequenos`, `legado-papeis-bug` | aprovado |
| `legado-grandes` | aprovado: ficam para a sessão seguinte |
| `doc-peso` | aprovado; a lista de cortes vem antes de cortar |

## A ordem dos blocos
1. Destravar: `AGENTS.md` e `GSD.md` só locais (fora do git, nos três clones), os três testes que os leem, a
   decisão 68, o `atualiza.sh` que pula o topo sem assinatura, as saídas que dizem, a poda no install, os pequenos
   do legado. Suíte, push, CI verde, `meow atualizar` nos três.
2. Ícones: a pata no Desempenho, o W1 no Wi-Fi, as orelhas no menu.
3. Movimento do painel do app.
4. Papéis: os retoques aprovados; corvo e campo-santo com folha antes.
5. Movimento do COSMIC, nível a nível, cada um provado no palco headless antes de valer na sessão dela.
6. Documentação, os dois defeitos de papel, vizinhos, a folga na Aurora (repositório do zsh).

## A linha de base (04/12, portátil)
`./tests/todos.sh`: 182 verdes, 2 pulados (`graficos-fonte-real.sh`, `dock-fonte-real.sh`, sem a fonte em
`~/.local/src`), 1 vermelho (`app-completo.py`, o teto de 240 s da gravação, com a máquina em uso). 1362 s.

## Depois, por AskUserQuestion (04/12, 20h)
- A chave pessoal dela (`id_ed25519_personal`, `SHA256:gSKcz6Nx…`) entra na lista de quem assina dos três PCs e em
  `dados/assinantes`: «Sim, põe a minha chave». Medido: a lista só tinha a chave do nitro-5, e nenhum commit feito nos
  PCs dela passava no `_at_assinado` (o `8536430` sai 1).
- Desenhos à mão: Startup, Cherry Studio e Câmera vão para `packs/meowsystem`; FogStripper, Forja e Pipeline seguem
  pessoais, copiados para o outro PC.
- Câmera: fica o desenho feito à mão, nos dois PCs (vence a escolha do Arcticons de 25/11, decisão 69).
- O ajuste do painel das 10h: «pior que não lembro». Fica como o install deixou.
- 21h35, AskUserQuestion: os seis applets com gato (Tocando agora, Ajustes rápidos, Status, Discos, Bateria ASCII, Modo
  leitura) entram no `meowsystem`: «Entram os seis». O `atualizar` do zsh (apt full-upgrade e topgrade) roda nos três
  PCs hoje: «Sim, nos três hoje».
- 21h40, AskUserQuestion, cortes de peso da documentação: os quatro aprovados. `meow.conf.exemplo` fica só com o que o
  painel lê (`# @`, `# >`, lista de opções); `docs/PACKS.md` vira guia curto e fichas; o LEIA-ME e os cabeçalhos dos
  patches viram um parágrafo cada e a `series` perde os blocos que se contradizem; as quatro pastas de `docs/sprints`
  de 23 a 25/11 saem para a cópia de segurança, com as pendências abertas num arquivo só.
- 22h05, texto dela: «Não podemos ter infos repetidas em arquivos diferentes. Simplificamos tudo resumimos tudo.
  Excluimos todo desnecessário». A tarefa está em `DOCUMENTACAO.md`.
