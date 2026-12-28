# Rumo: a cara de peregrinação

Data: 2026-12-28. Etapa 3b do plano `docs/superpowers/plans/2026-12-28-caminho-da-fe.md`. Completa a spec `2026-12-28-caminho-da-fe-design.md`: a regra do calendário, os desafios da semana, a regra dos 30 dias e a conta dos km continuam. Onde as duas discordarem sobre telas, nomes ou recompensas, vale esta.

## Para que serve

O Guilherme quer fazer várias peregrinações depois do Caminho da Fé e pediu para tirar a temática Léguas. O app passa a se chamar **Rumo** e fica centrado na peregrinação: o plano, a rota, as caminhadas e a viagem, com alguma gamificação junto.

## O que ele decidiu

1. **Nome:** Rumo, com a seta amarela pintada ao lado e a peregrinação do momento embaixo ("Caminho da Fé, 2027").
2. **Fica do jogo:** o carimbo de cada cidade, o carimbo da semana cumprida, os 4 chefes como "ensaios" (12, 24, 33 e 46 km), a festa quando sai um carimbo e o certificado da chegada.
3. **Sai:** XP, níveis e títulos, insígnias e troféus, a missão do dia, a contagem em léguas e o nome Léguas.
4. **Quatro telas:** Semana, Caminho, Credencial e Caminhadas, como nos mockups.
5. **Próximas peregrinações:** cada uma traz rota e plano de treino próprios, montados numa sessão quando ele decidir a próxima. Sem tela de cadastro.
6. **Peregrinação terminada:** fica guardada na Credencial, em "Peregrinações feitas". Semana e Caminho mostram só a do momento.
7. **Construção:** uma tela por vez, em cinco partes, e ele testa cada uma antes da próxima.

## Mockups

O HTML de cada um está em `docs/superpowers/specs/2026-12-28-rumo/`, com as cores, as letras e as medidas.

| Tela | Arquivo | Artifact |
|---|---|---|
| Semana e Credencial | `semana.html`, `credencial.html` | https://claude.ai/artifact/UnFveKaCNy6HLPJWZMqUmS |
| Caminho | `caminho.html` | https://claude.ai/artifact/XiuhS52WeUyB4dFWnS6zB1 |
| Caminhadas | `caminhadas.html` | https://claude.ai/artifact/7mULiHMZDyKS7d34EBDoU9 |
| Peregrinações feitas | `peregrinacoes-feitas.html` | https://claude.ai/artifact/EFr1SysuKdZ8BF7qbcLpFC |

`semana.html` e `credencial.html` são de antes de duas decisões. Neles, leia: o nome no topo é Rumo, com a rota embaixo; o treino termina em Consolação (161 km) e a viagem vai de 2 a 7/5, com Paraisópolis como primeiro dia. Nomes de cidade, datas e km vêm sempre de `config/world/`, nunca do mockup.

## As telas

**Topo, igual nas quatro.** Seta, Rumo, a peregrinação, o menu das quatro telas, "Faltam N dias para a largada" e "Buscar no Strava" (ou "Conectar com Strava", sem conexão). O horário da última busca fica em Caminhadas.

**Semana** (página inicial). O perfil de altitude da rota inteira, com onde ele está; clicar numa cidade abre a tela Caminho nela. Os itens da semana, os sete dias, a próxima parada, o próximo ensaio e a fila das 17 semanas. Três coisas do painel de hoje não aparecem no mockup e ficam: o peso da mochila da semana, a nota da semana e o aviso de quando a regra dos 30 dias reduz a longa. O perfil substitui a lista de cidades que hoje fica à direita.

**Caminho.** Junta Mapa e Fase: o perfil, o quadro da cidade escolhida (história, onde dormir com a indicada em destaque, apoio e relevo; só o que houver) e embaixo os quatro trechos do treino e os dias da viagem. Sem escolha, abre na próxima parada.

**Credencial.** Junta Diário e Troféus: a capa, um carimbo por cidade com a data em que ele chegou nela, o quadrado vazio das que faltam, o certificado e os ensaios. Embaixo, "Peregrinações feitas", que só aparece quando houver uma.

**Caminhadas.** Junta Histórico, Menu e Perfil: as caminhadas por semana, da mais nova para a mais antiga, com o que cada uma cumpriu (longa, dia seguinte, caminhada de 45 min, ensaio, carimbo de cidade). As da viagem ficam sob "A viagem". Ao lado, os totais, "Outras caminhadas" (as de fora de qualquer peregrinação), o Strava e a conta. Registrar, Editar e Excluir continuam aqui até a etapa 6 do plano.

**As outras** (entrar, primeiro acesso, registrar, rotas, escada) só recebem as cores, as letras e o nome novos. Registrar, rotas e escada saem na etapa 6.

## As recompensas

- **Festa:** só quando sai o carimbo de uma cidade, o da semana, um ensaio cumprido ou o certificado. Somem os avisos de "o chefe apareceu" e de título novo.
- **Ensaio:** a regra é a do chefe de hoje. Vale da semana dele em diante, sem prazo, então dá para cumprir atrasado.
- **O que não foi alcançado** fica em branco, sem punição e sem cobrança. A semana seguinte abre do mesmo jeito.
- **Carimbos das cidades:** os 16 desenhos, no estilo de linha do mockup, são feitos na parte 3. Com isso a etapa 4 do plano (arte nova) deixa de existir: insígnias, troféus e arte de chefe saem do app.

## Várias peregrinações

- Cada peregrinação é uma pasta em `config/world/` com os arquivos de hoje mais um com o nome, o ano, o último dia da viagem e o perfil de altitude. Hoje só existe a do Caminho da Fé.
- **A do momento** é a que já começou e não terminou. Se nenhuma estiver em curso, é a próxima já montada. Se também não houver próxima, é a última terminada, com o aviso "Peregrinação terminada".
- Ela termina no último dia da viagem (7/5/2027). No dia seguinte aparece em "Peregrinações feitas", e as caminhadas seguintes vão para "Outras caminhadas" até a próxima começar.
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
3. **Credencial.** Saem Diário e Troféus. Antes de construir, um mockup da festa e do certificado, que ainda não foram desenhados, e os 16 carimbos.
4. **Caminhadas.** Saem Histórico, Menu e Perfil.
5. **Limpeza e várias peregrinações.** Saem o cálculo de XP, níveis, missão, léguas e a arte sem uso; entram a pasta por peregrinação e "Peregrinações feitas".

Cada parte termina com revisão, cartões e um roteiro de 3 a 5 passos. O XP some das telas novas à medida que elas entram, e o cálculo sai na parte 5.

## Caminhos considerados

**Como trocar as telas.** (A) uma por vez, cada uma testável, com telas novas e antigas misturadas por um tempo; (B) tudo de uma vez, sem mistura, mas com um teste grande no fim; (C) telas novas ao lado das antigas e troca no fim, com dois conjuntos para manter. Ele escolheu A: o app continua funcionando durante a troca, e segue o método de uma etapa por vez.

## Fica com quem construir

- Nomes de rotas, classes e arquivos. Endereços antigos levam à tela nova que os substitui.
- Como desenhar o perfil em SVG a partir de `docs/superpowers/specs/2026-12-28-rumo/altitude.json` (pares km e altitude em metros, lidos do gráfico da AACF; aproximados entre as cidades).
- Os textos das telas, sem linguagem de jogo ("fase", "chefe", "viajante", "missão").

## Fica para a etapa 7 (a viagem)

- A regra do certificado e dos carimbos da viagem: hoje dependem dos km somados, e o GPS pode marcar menos do que a rota.
- A tela Semana nos dias da viagem. Até lá, vale o quadro dos dias de hoje, com a cara nova.
