# A energia do Ritual vem para o MeowSystem (09/12/2026)

O inventário (35 itens) está em `INVENTARIO.md`, nesta pasta. Pedido de quem usa: «o que for do Spellbook ou aurora
traremos pra cá pro nosso mod».

## As decisões (AskUserQuestion, 09/12, ~20h)
- D1 «Perfil de energia (system76-power, governor, EPP, boost, perfil de plataforma do Acer, persistência da NVIDIA)
  pela tomada e pela bateria: o MeowSystem assume» → «Meow assume». Chaves no `meow.conf` para o perfil na tomada e na
  bateria (e a persistência da GPU); o applet manda e o Meow mantém; o Ritual deixa de mexer. Acaba a briga do watchdog
  do nitro-5 e do `nitro-profiled` do portátil, que desfazem o perfil escolhido no applet.
- D2/D3 «As duas peças do Acer que mexem em kernel (`predator_v4` e o DKMS da trava de 80%)» → «Automático em Acer»:
  o install detecta Acer e instala os dois sem perguntar (módulo com commit pinado, pela ponte). É exceção escrita à
  regra do gesto: vira a decisão 73, com o sim citado, no mesmo commit do código.
- D4/D6 USB, SATA, ASPM sempre ligados, cmdline do kernel e ventoinhas (it87, NBFC) → «Ficam no Ritual».
- D5 Modo COOL e `aurora-switcher` → «Viram o Equilibrado», depois de medir.

## Ordem (do INVENTARIO, seção c), em blocos
1. Gatilho de boot do Meow (unidade de sistema que roda o `aplicar` no boot) e o Ritual passa a chamar o `energia.sh` do
   Meow no lugar do `aurora-energia` (sem janela: o Ritual só remove o seu depois do `aplicar` do Meow, e sem o Meow
   não remove nada).
2. D1: o perfil pela tomada e pela bateria no `energia.sh`, com o applet como dono do perfil escolhido.
3. D2/D3: o Acer automático.
4. D5: medir o COOL e o switcher e levar ao Equilibrado.
5. Tirar dos dois zsh o que o Meow assumiu (a lista d do inventário).

## Prova
Testes que mordem em cada regra; nos três PCs, o `estado` e duas passadas do `aplicar` (a 2ª vazia), o perfil escolhido
no applet que sobrevive a 20 min (o watchdog passa), e um boot de cada PC com a trava e o perfil de volta sozinhos.

## Fecho (09/12, 22h35)
Blocos 1, 2, 3 e 5 no ar. MeowSystem `master` em `f87d995` (desde `d98f06c`: conferente com 6 correções, vigia do sinal
`PowerProfileSwitch`, timer que pega a trava furada com a tomada parada, `logger` falso nos testes); Spellbook `62f0ded`
(branch + o modo bateria do André como recuo sem o Meow); Andromeda `49c8696`, recebido no `main` dela e publicado.
Nos três: `meowsystem-energia.timer` e `-vigia` ativos, duas passadas de `energia-aplicar` e de `acer-instalar` vazias,
`perfil_solto=nao`. nitro-5: o Ritual largou `aurora-energia`, sudoers, `99-aurora-bateria.rules`, `99-aurora-ultra-wifi.conf`
e as três peças do Acer; 2ª passada sem remoção; watchdog «sem desvio». PCs dela: `nitro-profiled` some, o drop-in do Wi-Fi
passa a ser o do Meow, dois self-heals.
Medido no caminho: a trava do nitro-5 furou com a tomada parada (80% das 18:46 às 21:15:45, depois até 100%, com
`health_mode`=1); rearmada às 22:17. A causa é hipótese (troca do `platform_profile`); o timer de 10 min agora rearma.
Falta: a prova de 20 min do perfil escolhido no applet e um boot de cada PC; a D5 (COOL) — com carga as três posturas
empatam (~1,7 M ops, 100 °C, 40 W), a medida parado foi suja duas vezes por carga de fundo; no portátil sobra o
`/etc/modprobe.d/acer-wmi-battery.conf` do Ritual ao lado do do Meow (inofensivo, mesma opção).
