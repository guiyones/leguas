# Rumo: a cara de peregrinação

Data: 2026-12-28. Etapa 3b do plano `docs/superpowers/plans/2026-12-28-caminho-da-fe.md`. Completa a spec `2026-12-28-caminho-da-fe-design.md`: a regra do calendário, os desafios da semana, a regra dos 30 dias e a conta dos km continuam. Onde as duas discordarem sobre telas, nomes ou recompensas, vale esta.

## Para que serve

O Guilherme quer fazer várias peregrinações depois do Caminho da Fé e pediu para tirar a temática Léguas. O app passa a se chamar **Rumo** e fica centrado na peregrinação: o plano, a rota, as caminhadas e a viagem, com alguma gamificação junto.

## O que ele decidiu

1. **Nome:** Rumo, com a seta amarela pintada ao lado e a peregrinação do momento embaixo ("Caminho da Fé, 2027").
2. **Fica do jogo:** o carimbo de cada cidade, o carimbo da semana cumprida, os 4 chefes como "ensaios", a festa quando sai um carimbo e o certificado da chegada.
3. **Sai:** XP, níveis e títulos, insígnias de fase e troféus, a missão do dia, a contagem em léguas e o nome Léguas.
4. **Quatro telas:** Semana, Caminho, Credencial e Caminhadas, como nos mockups.
5. **Próximas peregrinações:** cada uma traz rota e plano de treino próprios, montados numa sessão quando ele decidir a próxima. Sem tela de cadastro.
6. **Peregrinação terminada:** fica guardada na Credencial, em "Peregrinações feitas". Semana e Caminho mostram só a do momento.
7. **Ensaio é uma caminhada só:** 12 km (semana 3), 16 km (semana 7), 21 km (semana 11) e 28 km (semana 15, o maior dia da viagem). Substitui os dois dias seguidos somando 24, 33 e 46 km. Os dias seguidos continuam no treino, no item "no dia seguinte" da semana.
8. **Construção:** uma tela por vez, em cinco partes, e ele testa cada uma antes da próxima.

## Mockups

O HTML de cada um está em `docs/superpowers/specs/2026-12-28-rumo/`, com as cores, as letras e as medidas.

| Tela | Arquivo | Artifact |
|---|---|---|
| Semana | `semana.html` | https://claude.ai/artifact/N516DVvJLZZHYGEwGqRGaf |
| Credencial | `credencial.html` | https://claude.ai/artifact/UnFveKaCNy6HLPJWZMqUmS |
| Caminho | `caminho.html` | https://claude.ai/artifact/XiuhS52WeUyB4dFWnS6zB1 |
| Caminhadas | `caminhadas.html` | https://claude.ai/artifact/7mULiHMZDyKS7d34EBDoU9 |
| Peregrinações feitas | `peregrinacoes-feitas.html` | https://claude.ai/artifact/EFr1SysuKdZ8BF7qbcLpFC |

`credencial.html` é de antes de duas decisões. Nele, leia: o nome no topo é Rumo, com a rota embaixo; o treino termina em Consolação (161 km) e a viagem vai de 2 a 7/5, com Paraisópolis como primeiro dia. Nomes de cidade, datas e km vêm sempre de `config/world/`, nunca do mockup.

## As telas

**Topo, igual nas quatro.** Seta, Rumo, a peregrinação, o menu das quatro telas, "Faltam N dias para a largada" (some depois da largada, como hoje) e "Buscar no Strava" (ou "Conectar com Strava", sem conexão). O horário da última busca fica em Caminhadas.

**Semana** (página inicial). O perfil de altitude da rota inteira, com onde ele está; clicar numa cidade abre a tela Caminho nela. Os itens da semana, os sete dias, a próxima parada, o próximo ensaio e a fila das 17 semanas. Além do molde, ficam cinco coisas do painel de hoje, já no mockup novo: o peso da mochila da semana, a nota da semana, o aviso de quando a regra dos 30 dias reduz a longa, o aviso de que o ensaio pede mais do que o sugerido e por isso espera, e os ensaios atrasados. "Próximo ensaio" é o do trecho atual; os atrasados aparecem abaixo dele, em uma linha cada. Na fila das 17 semanas, o símbolo de uma semana de ensaio fica azul com borda vinho quando a semana está feita e o ensaio espera, e todo vinho quando os dois saíram. O perfil substitui a lista de cidades que hoje fica à direita. No perfil, a linha branca mostra só o que foi andado: se a viagem começar com o treino incompleto, fica um vão até Consolação, e as cidades puladas não contam como alcançadas. Se o treino acabar antes da largada, a placa diz "A viagem começa em 2/5" no lugar dos km. De 2/5 em diante, os ensaios que faltam somem da lateral e continuam na fila; um dia da viagem com os km ainda os cumpre.

**Caminho.** Junta Mapa e Fase: o perfil, o quadro da cidade escolhida (história, onde dormir com a indicada em destaque, apoio e relevo; só o que houver) e embaixo os quatro trechos do treino e os dias da viagem. Sem escolha, abre na próxima parada; com a rota completa, em Aparecida (a última cidade). A placa "Próxima parada" da Semana segue a mesma regra. No fim da tela, uma linha fechada, "O plano, semana por semana", abre a tabela das 17 semanas (começo, longa, dia seguinte, curtas, mochila e nota). "Você está aqui" aparece só na seta, que segue os km; a coluna do trecho segue o calendário e diz a semana ("Semanas 5 a 8, semana 6 agora") ou, na viagem, o dia ("De 2 a 7 de maio, 127 km a pé, dia 3 agora"). O aviso depois de registrar não fala em XP nem nível: "Caminhada registrada.", "Subida registrada." ou "2 caminhadas novas do Strava." (escolhas de 2026-12-29).

**Credencial.** Junta Diário e Troféus: a capa, um carimbo por cidade com a data em que ele chegou nela, o quadrado vazio das que faltam, o certificado e os ensaios. Embaixo, "Peregrinações feitas", que só aparece quando houver uma.

**Caminhadas.** Junta Histórico, Menu e Perfil: as caminhadas por semana, da mais nova para a mais antiga, com o que cada uma cumpriu (longa, dia seguinte, caminhada de 45 min, ensaio, carimbo de cidade). As da viagem ficam sob "A viagem". Ao lado, os totais, "Outras caminhadas" (as de fora de qualquer peregrinação), o Strava e a conta. Registrar, Editar e Excluir continuam aqui até a etapa 6 do plano. A meta diária sai da conta e do primeiro acesso, porque a missão do dia sai; os degraus da escada passam para o formulário de registrar escada, até ela sair.

**As outras** (entrar, primeiro acesso, registrar, rotas, escada) só recebem as cores, as letras e o nome novos. Registrar, rotas e escada saem na etapa 6.

## As recompensas

- **Festa:** só quando sai o carimbo de uma cidade, o da semana, um ensaio cumprido ou o certificado. Se uma caminhada render mais de um, é uma festa só, com todos. Somem os avisos de "o chefe apareceu" e de título novo, e a festa e o certificado do fim do treino: em Consolação sai o carimbo da cidade. As telas aprovadas em 2026-12-29 estão em `festa-e-certificado.html`: uma conquista, com o carimbo grande e a história; várias, lado a lado, em mais linhas quando passam de três; e a chegada, com o certificado. Depois da festa, o quadro "Certificado da chegada" da Credencial abre o certificado grande.
- **Ensaio:** cumpre com uma caminhada que chegue aos km dele. A longa da semana pode cumprir os dois; se ela foi reduzida pela regra dos 30 dias, o carimbo da semana pode sair e o ensaio espera. As distâncias mudam em `config/world/` na parte 1. Vale da semana dele em diante, sem prazo, então dá para cumprir atrasado.
- **O que não foi alcançado** fica em branco, sem punição e sem cobrança. A semana seguinte abre do mesmo jeito.
- **Carimbos das cidades:** os 16 desenhos, no estilo de linha do mockup, são feitos na parte 3. Com isso a etapa 4 do plano (arte nova) deixa de existir: as insígnias de fase, os troféus e a arte de chefe saem do app.
- **Insígnia do ensaio:** cada um dos 4 ensaios (12, 16, 21 e 28 km) tem um desenho próprio, em vinho, no lugar do selo simples do mockup. Aparece na Credencial e na festa. Na fila das 17 semanas e na lateral da Semana, onde o espaço é pequeno, continua o símbolo com o número da semana. Os 4 desenhos entram no mesmo mockup dos 16 carimbos, que ele aprova antes da parte 3. Aprovados em 2026-12-29: `carimbos-e-insignias.html`. O ensaio de 16 km passa a se chamar "Bota Amaciada".

## Várias peregrinações

- Cada peregrinação é uma pasta em `config/world/` com os arquivos de hoje mais um com o nome, o ano, o último dia da viagem e o perfil de altitude. Hoje só existe a do Caminho da Fé. Esse arquivo nasce na parte 1, porque o topo e o perfil já precisam dele; a parte 5 traz a pasta por peregrinação e a escolha da do momento.
- **A do momento** é a que já começou e não terminou. Se nenhuma estiver em curso, é a próxima já montada. Se também não houver próxima, é a última terminada, com o aviso "Peregrinação terminada" no topo; nesse caso a Credencial a mostra só em "Peregrinações feitas", sem repetir em cima. O app para de pedir: a Semana mostra "Peregrinação terminada" com os números (mockup `semana-terminada.html`), e nem ela nem o Caminho mostram próxima parada. Se o GPS marcou menos que a rota, a linha do perfil fica onde os km pararam, sem arredondar, e o Caminho abre na última cidade alcançada.
- Ela termina no último dia da viagem (7/5/2027). No dia seguinte aparece em "Peregrinações feitas", e as caminhadas seguintes vão para "Outras caminhadas" até a próxima começar.
- As chaves (cidades, trechos, ensaios) não se repetem entre peregrinações; ao carregar, o app recusa repetição. Assim, a festa de Aparecida numa rota futura não se confunde com a de 2027, e nenhuma comemoração guardada é apagada.
- Tudo continua calculado das caminhadas. Nada novo é gravado no banco.

## Limites

- Só PC. Nada de celular.
- Nenhuma tabela nem registro é apagado: missões, escada, rotas e comemorações antigas ficam guardadas, sem tela depois da etapa 6.
- O nome muda no que ele vê (telas, aba do navegador, e-mail do código de acesso). A pasta, o repositório e o banco continuam `leguas`.
- O app não escreve no Strava. A linha "🥾 Léguas" na descrição das atividades sai na parte 5; estava prevista na tarefa 5.1 do plano.

## O que estragaria tudo

- O app cobrar mais do que o plano manda.
- A troca de telas mudar a posição, os km ou as semanas cumpridas.
- O app ficar fora do ar ou sem alguma função em 4/1, quando as caminhadas começam a contar.

## As cinco partes

1. **Nome, cores, menu e Semana.** Topo e menu novos em todas as telas; o menu leva às telas antigas enquanto a nova não existe (Caminho → Mapa, Credencial → Diário, Caminhadas → Histórico). Fase, Troféus, Menu e Perfil continuam acessíveis por links nessas telas até a parte que as substitui.
2. **Caminho.** Saem Mapa e Fase.
3. **Credencial.** Saem Diário e Troféus. Antes de construir, um mockup da festa e do certificado, que ainda não foram desenhados, e outro com os 16 carimbos e as 4 insígnias dos ensaios.
4. **Caminhadas.** Saem Histórico, Menu e Perfil.
5. **Limpeza e várias peregrinações.** Saem o cálculo de XP, níveis, missão, léguas e a arte sem uso; entram a pasta por peregrinação e "Peregrinações feitas".

**Datas.** A parte 1 é a meta para 4/1, sem ser condição: o app de hoje já conta a partir dessa data. As partes 2 a 5 vêm com o app em uso. Cada parte só entra inteira e testada, e o app funciona em qualquer parada entre uma e outra. Antes e depois de cada uma, conferir que os km, a posição e as semanas feitas são os mesmos; a única diferença esperada são as distâncias dos ensaios, na parte 1, antes de 15/2.

Cada parte termina com revisão, cartões e um roteiro de 3 a 5 passos. A parte 1 atualiza o `CLAUDE.md` e a linha "tom de jogo" do `STYLE.md`. Ao escrever as tarefas, o plano é acertado: a etapa 4 sai, e da 5.1 e da 6 sai o que já foi feito aqui (missão, XP e a escrita no Strava). O XP some das telas novas à medida que elas entram, e o cálculo sai na parte 5.

## Caminhos considerados

**Como trocar as telas.** (A) uma por vez, cada uma testável, com telas novas e antigas misturadas por um tempo; (B) tudo de uma vez, sem mistura, mas com um teste grande no fim; (C) telas novas ao lado das antigas e troca no fim, com dois conjuntos para manter. Ele escolheu A: o app continua funcionando durante a troca, e segue o método de uma etapa por vez.

## Fica com quem construir

- Nomes de rotas, classes e arquivos. Endereços antigos levam à tela nova que os substitui.
- Como desenhar o perfil em SVG a partir de `docs/superpowers/specs/2026-12-28-rumo/altitude.json` (pares km e altitude em metros, lidos do gráfico da AACF; aproximados entre as cidades).
- Os textos das telas, sem linguagem de jogo ("fase", "chefe", "viajante", "missão").

## Fica para a etapa 7 (a viagem)

- A regra do certificado e dos carimbos da viagem: hoje dependem dos km somados, e o GPS pode marcar menos do que a rota.
- A tela Semana nos dias da viagem. Até lá, vale o quadro dos dias de hoje, com a cara nova.
