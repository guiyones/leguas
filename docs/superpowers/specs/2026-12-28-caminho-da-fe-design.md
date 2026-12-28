# Léguas rumo ao Caminho da Fé: design

Data: 2026-12-28. Substitui o conteúdo do mundo atual (Trilha do Vento Austral) e muda o relógio do jogo. A lógica de fases, desafios, carimbos, chefes, marcos e insígnias continua.

> **Mudança em 2026-12-28 (etapa 3c do plano): a largada passou de Paraisópolis para Consolação.** Vale o que está aqui onde o texto abaixo disser outra coisa:
> - A viagem vai de domingo 2/5 a 7/5/2027: Consolação → Paraisópolis (21 km) e depois os cinco dias de antes, 127 km em 6 dias. São 6 fases na região 2, que começa em 2027-05-02.
> - O treino termina em Consolação: a região 1 é "Rumo a Consolação", com 161 km de mapa, e a fase 4 vai até o km 161. Os 520 km planejados ficam.
> - A semana 17 vai de 26/4 a 1/5; o domingo 2/5 já é da viagem.

## Para que serve

O Guilherme vai fazer a pé o Caminho da Fé, de Paraisópolis (MG) a Aparecida (SP), de 3 a 7/5/2027. O treino tem 17 semanas, de 4/1 a 2/5/2027, e está descrito em `~/Projects/reports/Caminho da Fé Paraisópolis Aparecida.md`, seção "Dezessete semanas levam a caminhada longa de 10 para 28 km".

O Léguas passa a ser o painel desse treino, com cara de jogo. Ele abre no PC, vê o que tem de fazer na semana, e o que ele caminhou aparece sozinho, vindo do Strava.

## O que ele decidiu

1. O plano de treino vira o jogo. A lógica de hoje fica; o mundo inventado e as quilometragens dão lugar ao Caminho da Fé e ao plano.
2. O calendário manda. Cada semana tem data e fecha no domingo. Fez os desafios: ganha o carimbo. Não fez: fica sem carimbo, sem punição, e a semana seguinte abre do mesmo jeito.
3. Durante o treino, o viajante anda pelas cidades reais do ramal até chegar a Paraisópolis. A viagem de 3 a 7/5 é a parte final do jogo, km por km até Aparecida. Os marcos da parte final ficam visíveis desde o começo, com as informações do relatório.
4. Força fica fora do Léguas. O jogo só lê e cobra caminhada. A mochila não é cobrada: o jogo mostra o peso da semana e, se ele escrever o peso na atividade do Strava, o Léguas lê.
5. O painel do PC é o da versão "semana em foco" do mockup: https://claude.ai/artifact/PXHuCUw5svnVCBbdAz7LqZ
6. O jogo começa do zero em 4/1/2027. Nada é apagado, nem as comemorações do Vento Austral (ver "Comemorações antigas"). As caminhadas de dezembro que vierem do Strava servem só para a regra dos 30 dias.
7. Até 4/1 entram o plano no jogo e o painel. O mapa com histórias e a arte nova vêm logo depois, antes do Strava, enquanto ele não assina. O Strava real e a limpeza ficam para quando ele assinar.

Outras regras dele:
- Só PC. Nada de celular nem app Android por enquanto.
- Sem registro manual: o Strava é o único registrador, e o Léguas só lê.
- Ele só vai assinar o Strava e criar o app por volta de 10/1/2027.

## Objetivos

- Abrir o Léguas no PC e saber, em uma tela, o que fazer nesta semana e o que já foi feito.
- Ver as 17 semanas de uma vez, com onde ele está.
- Os treinos entram sozinhos pelo Strava.
- Manter o gosto de jogo: fases, chefes, carimbos, insígnias, mapa.

## Fora do escopo

- Celular e app Android.
- Treino de força, escada e qualquer atividade que não seja caminhada ou trilha.
- Escrever qualquer coisa no Strava.
- Outros jogadores.

## O que estragaria tudo

- O jogo cobrar mais do que o plano manda (risco de lesão).
- Uma semana ruim deixar o jogo "atrasado" em relação ao calendário.
- Precisar digitar treino no Léguas depois que o Strava estiver ligado.
- O viajante chegar a Paraisópolis muito antes ou muito depois da semana 17 sem motivo claro.

## Caminhos considerados

**Relação entre o plano e o jogo.** (A) O plano vira o jogo, com o conteúdo trocado; (B) painel do plano ao lado do jogo atual; (C) painel sem jogo. Escolhido A: uma coisa só para olhar e manter, e tudo na tela fala do Caminho. B manteria dois jogos, e C tira o "joguinho" que ele pediu.

**Relógio da semana.** (A) Calendário; (B) como hoje, a semana vira quando ele completa os km. Escolhido A: a data da viagem é fixa, e as semanas de alívio e de redução só fazem sentido na data certa.

**Mapa.** (A) O treino percorre o ramal até Paraisópolis e a viagem real é a parte final; (B) o treino percorre Paraisópolis–Aparecida em escala. Escolhido A: o jogo e a vida terminam no mesmo lugar e no mesmo dia.

**Fonte dos treinos.** Strava, Samsung Health ou os dois. Escolhido Strava: é o único com API na nuvem que um app no PC lê. O Samsung Health só é lido por app Android, dentro do celular. Ele pode gravar pelo Samsung Health, que repassa ao Strava as atividades com GPS.

**Como mudar o código.** (A) Adaptar `World`, `User::Journey` e `User::WeekProgress` para semanas com data; (B) criar um módulo de plano de treino novo ao lado. Escolhido A, porque foi o que ele pediu ("seguindo essa mesma lógica de jogo") e porque fases, chefes, marcos, XP e comemorações já funcionam em cima desses modelos.

## O mundo novo

Dois arquivos em `config/world/`. O Vento Austral vai para `config/world/standby/`, sem apagar.

### Região 1: Rumo a Paraisópolis (o treino)

- Começa em 2027-01-04. Tem 17 semanas em 4 fases.
- O mapa é o ramal principal do Caminho da Fé, de Águas da Prata a Paraisópolis: 182 km. Trechos (conferidos na Planilha 15 da AACF, edição 19.3, de 31/12/2026; ver `docs/fontes-do-mundo.md`): Águas da Prata –30– Andradas –16– Serra dos Lima –6– Barra –14– Crisólia –6– Ouro Fino –10– Inconfidentes –20– Borda da Mata –18– Tocos do Moji –22– Estiva –19– Consolação –21– Paraisópolis.
- **Escala.** O treino inteiro soma de 524 km (caminhadas da semana a 5 km/h) a 555 km (a 6 km/h), contando longas, dias seguintes e caminhadas da semana. O total planejado é 520 km, um pouco abaixo, para que cumprir só o plano, mesmo a 5 km/h, já leve a Paraisópolis com folga. O mapa tem 182 km. Cada km caminhado move o viajante `km do mapa ÷ km planejados` (perto de 0,35 km). A tela sempre mostra os km reais; só o boneco anda em escala. O total planejado fica no YAML da região (`planned_km`).

| Fase | Semanas | Datas | Termina em (km do mapa) | Chefe (semana) |
|---|---|---|---|---|
| 1 | 1 a 4 | 4/1 a 31/1 | Andradas (30) | uma caminhada de 12 km (semana 3) |
| 2 | 5 a 8 | 1/2 a 28/2 | Ouro Fino (72) | dois dias seguidos somando 24 km (semana 7) |
| 3 | 9 a 12 | 1/3 a 28/3 | Tocos do Moji (120) | dois dias seguidos somando 33 km (semana 11) |
| 4 | 13 a 17 | 29/3 a 2/5 | Paraisópolis (182) | ensaio geral: dois dias seguidos somando 46 km (semana 15) |

A semana depois do chefe é sempre a de alívio. Nomes das fases, das insígnias e textos dos marcos: a cargo de quem construir, no tom do `STYLE.md`, com cidades e fatos reais.

**Desafios de cada semana.** Longa, dia seguinte e mochila vêm da tabela do relatório (em faixa, vale o menor número). A quantidade de caminhadas da semana também, menos na semana 16, onde o relatório só diz "volume −25%". Os minutos são proposta desta spec: o relatório só dá minutos nas semanas 1 a 3 (45 a 60) e 17 (30 a 45).

| Sem. | Longa (km) | Dia seguinte (km) | Caminhadas da semana | Mochila (texto) |
|---|---|---|---|---|
| 1 | 10 | — | 2 de 45 min | 2–3 kg |
| 2 | 11 | — | 2 de 45 min | 3 kg |
| 3 | 12 | — | 2 de 45 min | 3–4 kg |
| 4 | 10 | — | 2 de 45 min | 3–4 kg |
| 5 | 13 | — | 3 de 45 min | 4–5 kg |
| 6 | 14,5 | 6 | 3 de 45 min | 4–5 kg |
| 7 | 16 | 8 | 3 de 45 min | 5 kg |
| 8 | 12 | — | 2 de 45 min | 5 kg |
| 9 | 17,5 | 10 | 3 de 45 min | 5–6 kg |
| 10 | 19 | 10 | 3 de 45 min | 6 kg |
| 11 | 21 | 12 | 3 de 45 min | 6–7 kg |
| 12 | 15 | — | 2 de 45 min | 6–7 kg |
| 13 | 23 | 15 | 3 de 45 min | peso real |
| 14 | 25 | 18 | 3 de 45 min | peso real |
| 15 | 26 | 20 | 2 de 45 min | kit completo |
| 16 | 15 | — | 2 de 45 min | peso real |
| 17 | 10 | — | 2 de 30 min | metade do peso |

O que a tabela do relatório tem e o jogo só mostra como texto da semana, sem cobrar: sessão de subida ou escada, descidas, bastões, alvos de desnível (+600 m, +800 a 1.000 m), medir a perda de suor, feriados e a coluna "Observação".

### Região 2: O Caminho (a viagem)

- Começa em 2027-05-03. Escala 1: cada km caminhado é um km no mapa.
- Paraisópolis → Luminosa → Campista → Campos do Jordão → Pedrinhas → Aparecida, com os km e os desníveis da tabela "Terça é o dia da serra e quinta é o dia dos joelhos" do relatório.
- Os marcos trazem o que o relatório levantou: onde dormir, trechos sem apoio, altitude, horários.
- Recomendação para quem construir: uma fase por dia (5 fases), cada dia com seu chefe, para reusar a regra "um chefe por fase". A Serra da Luminosa (terça) e a descida das Pedrinhas (quinta) são os chefes de destaque. Esta parte só precisa estar pronta em abril e pode ser detalhada numa spec curta própria.
- Na etapa 1 a região 2 já entra no YAML, para aparecer no mapa desde o começo: 5 fases, uma por dia, cada uma com nome, km (o menor da faixa do relatório: 24, 20, 14, 28 e 20) e um marco na cidade de chegada, com uma linha de texto. Sem chefes, sem semanas e sem as dicas completas, que entram na etapa 7.

## Regras do jogo que mudam

**Semana por data.** A semana N da região 1 vai de `starts_on + 7×(N−1)` (segunda) até o domingo. As caminhadas de um dia contam para a semana daquela data. A semana atual é a da data de hoje. Antes de 4/1 o painel mostra a semana 1 como "começa em 4/1".

**Carimbo da semana.** Sai quando todos os desafios da semana estão feitos, na hora. Não depende mais de o viajante alcançar um km. Semana encerrada sem os desafios fica sem carimbo, para sempre, e nada mais acontece.

**Carimbo dourado dos marcos.** Deixa de existir. Hoje ele liga a semana ao marco que fica no km final dela, e com a semana por data esse vínculo some. Ficam o selo da semana (pelos desafios) e o carimbo comum da cidade (quando o viajante passa por ela). Escolha desta spec.

**Desafios.** Três tipos:
- `long_walk`: uma caminhada na semana com pelo menos os km da longa sugerida (ver a regra dos 30 dias). Vale em qualquer dia, não só no sábado.
- `next_day_walk` (novo): no dia seguinte ao da longa, uma caminhada com pelo menos os km do "dia seguinte". Os dois dias precisam estar na mesma semana.
- `walks`: N caminhadas de pelo menos X minutos (já existe). A longa e a do dia seguinte não contam aqui.
Qual é qual: só pode ser a longa uma caminhada que chega aos km da longa sugerida. Entre essas, vale a de mais km (empate: a primeira), com preferência para as que têm o dia seguinte cumprido; assim, uma caminhada maior feita depois não desfaz o par nem tira um carimbo já ganho. A do dia seguinte é a de mais km do dia logo depois da longa, e também precisa chegar aos km pedidos. Todas as outras, inclusive uma segunda caminhada comprida ou uma que ficou abaixo do pedido, contam em `walks` se tiverem os minutos.
Os km da longa, do dia seguinte e dos chefes são comparados com uma casa decimal, como a tela mostra: 9,96 km aparece como 10 km e vale 10. No chefe de dias seguidos, arredonda-se a soma dos dias.
XP: `next_day_walk` vale 30, igual à longa.
O desafio `stairs` sai. Nenhum desafio exige peso de mochila.

**Regra dos 30 dias (longa sugerida).** Na segunda-feira de cada semana o jogo calcula a longa sugerida:
- `teto` = a caminhada mais longa dos 30 dias anteriores à segunda × 1,15, arredondado para 0,5 km;
- `sugerida` = o menor entre a longa do plano e o teto, e nunca menos que 10 km (o começo do plano).
- Sem nenhuma caminhada nos 30 dias: 10 km.
O desafio da longa usa a sugerida. Quando ela é menor que a do plano, o painel mostra as duas ("plano: 19 km; sugerida: 14 km, pela sua mais longa do mês"). Quando a sugerida é o piso, o painel diz isso ("plano: 11 km; sugerida: 10 km, o começo do plano"). O 1,15 e o piso de 10 km são proposta desta spec: o estudo citado no relatório fala em risco acima de 10 a 30% e é com corredores. O próprio plano nunca cresce mais que cerca de 12% sobre a mais longa do mês.
A conta usa sempre as caminhadas que o Léguas tem no momento. Se uma caminhada antiga chegar depois (é o caso da primeira conexão com o Strava), a sugerida de uma semana pode mudar, e o carimbo junto. Isso é aceito: na prática só acontece em torno da primeira conexão.
O "dia seguinte" não tem conta própria; se a sugerida da longa cair, ele cai na mesma proporção, arredondado para 0,5 km.

**Posição no mapa.**
- Só contam caminhadas a partir de 2027-01-04.
- Na região 1: posição = km caminhados na região × escala, no máximo até Paraisópolis.
- A partir de 2027-05-03 o viajante está em Paraisópolis, tenha chegado ou não, e só as caminhadas dessa data em diante movem a região 2. Marcos da região 1 que ele não alcançou ficam sem carimbo e sem XP.

**Chefes.** O chefe deixa de travar o viajante.
- O chefe aparece na segunda-feira da semana dele (campo novo `week` no chefe).
- Cai quando ele faz o feito do chefe, nessa semana ou em qualquer dia depois: uma caminhada de X km (`distance`) ou dois dias seguidos somando X km (`consecutive_days`, com `load_kg: 0`).
- Um chefe não depende do anterior, e os da viagem não dependem dos do treino. Os mesmos dias podem derrubar mais de um.
- Derrubar o chefe dá a insígnia da fase. Chefe que não caiu fica esperando, sem prazo e sem consequência.
- O jogo nunca manda fazer o chefe. O que o painel pede na semana é a longa sugerida. Se o sugerido da semana estiver abaixo do feito do chefe, o painel diz que o chefe espera ("O chefe pede uma caminhada de 12 km; o sugerido para esta semana é 10 km. Ele espera."). No chefe de dias seguidos, o sugerido é a longa mais o dia seguinte, quando a semana tem um ("O chefe pede 24 km em 2 dias seguidos; o sugerido para esta semana é 21 km, somando os dois dias. Ele espera.").
- A fase atual do painel é a da data de hoje. A fase conta como concluída (insígnia) quando o chefe cai, não importa a data.
- A região conta como concluída (comemoração, certificado e "Concluída" no mapa) quando o viajante chega ao fim dela: Paraisópolis no treino, Aparecida na viagem. Chefe que ainda espera não segura a chegada; só deixa a insígnia dele faltando.
- Saem do `User::Journey` a trava no fim da fase e os km guardados. Os tipos de chefe de escada saem.
Por que mudar: com a trava de hoje, um chefe perdido seguraria o viajante e todos os chefes seguintes, e o chefe com km fixo cobraria mais do que a regra dos 30 dias permite.

**Comemorações antigas.** Hoje, a cada caminhada salva, o Léguas apaga as comemorações cuja chave não está na jornada atual (`User::Celebrations`). Com o mundo trocado isso apagaria as do Vento Austral. A limpeza passa a apagar só chaves que existem no mundo atual. Os títulos de nível são a exceção: valem em qualquer mundo, então com o jogo zerado eles voltam a ser comemorados quando forem reconquistados.

**XP e nível.** Como hoje, menos o que saiu: 10 XP por km real, marcos, fases, desafios da semana e carimbo. Saem o XP de escada e o da missão do dia. Tudo zerado em 4/1.

**Mochila.** `Walk#load_kg` só é preenchido quando ele escreve o peso no título ou na descrição da atividade no Strava ("mochila 5kg", "mochila 5,5 kg"). Sem isso fica vazio, e as telas mostram o peso da semana do plano como lembrete.

## Strava

Ele assina e cria o app por volta de 10/1. O código fica pronto antes, testado com o Strava de mentira dos testes; a primeira conexão real é o teste final da etapa.

- **Só leitura.** Escopo `activity:read_all`. Saem a escrita na descrição (`Strava::GameLine`, `Strava::WriteBackJob`, `update_description`) e o `activity:write`.
- **Janela de 30 dias.** Toda busca pede as atividades dos últimos 30 dias, com paginação (100 por página, até acabar). É o que traz as caminhadas de 4/1 em diante quando a conexão chegar, e as de dezembro para a regra dos 30 dias. A validação de data da caminhada (hoje 7 dias) aceita 30 dias para o que vem do Strava.
- **Tipos aceitos:** `Walk` e `Hike`, como hoje.
- **Mochila:** para cada caminhada nova, uma chamada a mais (`GET /activities/:id`) para ler a descrição.
- **Falha não conta como busca feita.** Hoje `synced_at` é gravado antes da chamada; uma busca que falha deve liberar a próxima tentativa (achado 1 da revisão de 12/12).
- **Assinatura:** a API exige assinatura do Strava para apps do nível padrão desde 1/6/2026 (anúncio "An Update To Our Developer Program"). Na primeira conexão, confirmar o status que o Strava devolve quando o token é revogado (hoje o código trata 400 como desconexão) e o que ele devolve sem assinatura.

**De 4/1 até a conexão.** Se ele gravar as caminhadas no app do Strava (ou no Samsung Health ligado ao Strava), elas entram sozinhas na primeira busca. Se alguma não estiver no Strava, a tela antiga de registrar caminhada ainda existe até a limpeza e serve de reserva. Por isso a limpeza só acontece depois da conexão real.

## O painel do PC

Página inicial nova (`root`), pensada para tela larga, seguindo o quadro A do mockup (cópia em `docs/superpowers/specs/assets/2026-12-28-painel/semana-em-foco.html`). Disposição: à esquerda, mais larga, a Semana em cima e os Dias embaixo; à direita, o Mapa em lista vertical; embaixo, na largura toda, as 17 semanas. Cores e fontes do Léguas de hoje (`app/assets/tailwind/application.css`). Quatro blocos e um topo:

- **Topo:** dias que faltam para a largada (3/5/2027), situação do Strava (quando buscou, "Buscar agora", ou "Ligar ao Strava" se não houver conexão).
- **Semana:** fase, "Semana N de 17", datas, os desafios com o estado de cada um, a mochila da semana e o texto de lembrete. A longa por fazer mostra o dia sugerido (sábado, ou o que a semana disser no YAML em `long_walk_weekday`; a da semana 17 é na segunda, 26/4), e o dia seguinte acompanha a longa feita; quando esse dia já passou ou cai fora da semana, aparece "por fazer".
- **Dias:** segunda a domingo, com as caminhadas de cada dia (km e tempo) e o dia de hoje marcado.
- **Mapa:** lista das cidades da região 1 e, destacada, a da região 2, com onde o viajante está, o próximo marco e os km reais andados.
- **17 semanas:** uma barra por semana com a longa do plano, as semanas de alívio, as de chefe, a semana atual e quais têm carimbo. No fim, a viagem.

A busca no Strava dispara ao abrir o painel, como hoje ao abrir a Fase e o Menu. As páginas de Fase e Menu deixam de ser a entrada; o que elas têm de útil que não esteja no painel (chefe da fase, por exemplo) pode continuar acessível por link. Decisão de quem construir: manter a página da Fase como está, só com o conteúdo novo.

## O que sai

Depois da conexão real com o Strava: telas de registrar e editar caminhada, escada (`stair_sessions`), rotas salvas (`routes`), missão do dia, ligar e separar caminhada manual, desafios e chefes de escada. As tabelas e os dados ficam no banco; saem as telas, as rotas e o que o jogo lê delas. O Histórico vira só leitura.

## Corte

Até 4/1:
1. O plano no jogo (mundo novo, semana por data, desafios, regra dos 30 dias, zerado em 4/1). Usa a arte que já existe, com os arquivos copiados para as chaves novas.
2. O painel do PC.

Em seguida, enquanto ele não assina o Strava:
3. Mapa com os km oficiais conferidos e os marcos com história e dicas do relatório.
4. Arte nova: insígnias, carimbos, chefes, comemorações.

Quando ele assinar o Strava (por volta de 10/1):
5. Strava de verdade. O código pode ser escrito antes, com o Strava de mentira dos testes; a etapa só fecha com o teste na conta dele. Se a assinatura sair no meio da etapa 3 ou 4, o Strava entra assim que a etapa em andamento terminar.
6. Limpeza do que saiu.
   Antes da arte (item 4) entra a etapa 3b, "a cara de peregrinação", com spec própria: sai a temática Léguas, e as outras telas ganham o estilo do painel (decisão dele em 2026-12-28).

Até abril:
7. A viagem (região 2 completa).

## Fica com quem construir

- Nomes de fases, insígnias, chefes e textos dos marcos.
- Formato exato do YAML novo e o que fazer com as validações antigas (`weeks.sum == km` deixa de valer).
- Como tratar o mundo pequeno de `test/world/` e os testes de `User::Journey`.
- Página da Fase: manter ou enxugar.
- Os 14 testes de navegador que já falhavam no `main` (Chrome x Selenium): arrumar o ambiente antes da etapa do painel.

## Pendências que saem desta spec

Para `docs/pendencias.md`: achados 2 e 3 da revisão de 12/12 (acesso recusado apaga a conexão sem aviso; "Nada novo" com outra busca rodando); celular e app Android; cobrar desnível nas semanas 13 a 15 a partir da subida que o Strava informa.
