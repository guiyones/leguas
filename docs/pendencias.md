# Pendências

## Para retomar o Rumo (origem: decisão do usuário, 2026-12-29)
A etapa 3b está na `main` pelo PR #26 (merge `2df0727`). A etapa 5 fica para outro dia: só começar com o ok do usuário, numa branch nova a partir da `origin/main`. Esta nota foi escrita na branch `caminho-da-fe`, depois do merge: levar para a branch nova.

- **Etapa 5, Strava de verdade** (tarefas 5.1 a 5.4 de `docs/superpowers/plans/2026-12-28-caminho-da-fe.md`; a 4 foi cancelada). A busca passa a cobrir 30 dias, uma busca que falha pode ser repetida na hora, e o peso da mochila é lido do título ou da descrição da atividade. A permissão só de leitura já está pronta. As tarefas 5.1 a 5.3 podem ser feitas antes da assinatura.
- **A etapa só fecha com a primeira conexão real** (tarefa 5.4, a mesma "Tarefa 8" logo abaixo), que depende de o usuário assinar o Strava, por volta de 10/1/2027.
- **Verificações do GitHub na `main`:** `.github/workflows/ci.yml`, linha 6, aponta para `master`, e por isso elas só rodam nos PRs. Trocar por `main` no começo da etapa 5, com o ok do usuário.
- **Antes de pôr no ar:** testar a publicação pelo Kamal com o net-ssh 8 (seção "Antes de pôr o Rumo no ar").
- **Os 13 passos de teste** pulados continuam disponíveis (seção "Os 13 passos de teste do Rumo foram pulados").

## Extensão do Strava

### Próxima etapa
- **Tarefa 8 do plano** (`docs/superpowers/plans/2026-10-28-strava.md`): assinar o Strava, criar o app em strava.com/settings/api, colocar `client_id`, `client_secret` e as chaves de criptografia nas credentials, e fazer a primeira conexão de verdade.
- Na tarefa 8, confirmar que o Strava responde **400** quando o refresh token foi revogado (revogar em strava.com/settings/apps e buscar). O código trata o 400 como desconexão. Se o Strava responder outra coisa, ajustar `Strava::Client#refresh`.

### Ficou para depois (pequeno)
- `Strava::Client.test_double || Strava::Client.new` se repete em 4 controllers. Juntar num método só.
- A busca automática não é cancelada se você sair da página antes de ela terminar.
- O código OAuth (`code`) aparece no log de desenvolvimento. Dá para filtrar em `filter_parameters`.
- Uma atividade do Strava recusada (mais de 100 km no dia ou mais de 10.000 m de subida) some sem registro no log (origem: revisão da parte 5 do Rumo, 2026-12-29).
- Teste que falta: o caso em que ligar falha e a atividade entra como nova.

### Da revisão de 12/12 (achados 2 e 3)
- Fora do "Buscar agora", o acesso recusado pelo Strava apaga a conexão sem avisar.
- "Buscar agora" responde "Nada novo" quando outra busca ainda está rodando.

## Caminho da Fé (origem: spec de 2026-12-28)
- Celular e app Android: por enquanto, só PC.
- Cobrar desnível nas semanas 13 a 15 pela subida que o Strava informa.

### Ruby deste computador (origem: construção, 2026-12-29)
- Este computador roda o projeto com o Ruby 3.4.7, o padrão da máquina, e não com o do `.ruby-version`. O 3.4.7 tem as mesmas falhas de segurança, corrigidas na 3.4.13. Vale para os outros projetos também: decidir à parte.

### Antes de pôr o Rumo no ar (origem: construção, 2026-12-29)
- A publicação pelo Kamal ainda não foi testada com o net-ssh 8, que entrou na atualização das 22 bibliotecas com falhas de segurança. Conferir antes do primeiro `kamal deploy`.

### Da revisão completa do PR #26 (origem: revisão, 2026-12-29)
- `Strava::Connection.connect!` e `sync!` não têm a versão sem `!`, que o STYLE.md pede. Renomear junto da tarefa 5.2.
- `scopes` da conexão é gravado e ninguém lê. Decidir depois da primeira conexão de verdade (tarefa 5.4).
- Na 5.4, conferir também o que o Strava responde a um refresh token já usado.
- Também na 5.4: se o Strava recusar um refresh token já usado, duas renovações no mesmo instante ainda podem apagar a conexão, e é preciso conectar de novo.
- Casos raros da caminhada à mão com o Strava, que somem na tarefa 6.1. Com duas à mão e duas do Strava parecidas no mesmo dia, ligar sempre o par mais próximo pode deixar uma de cada lado sem par, e o dia soma km a mais (à mão 5,2 e 4,6; Strava 5,6 e 5,0). Ao separar, um tempo digitado exatamente igual ao do Strava também é apagado.
- Repetições pequenas, sem efeito na tela: `WalkHistory#feats` (vai e volta pela chave), `LongWalkSuggestion#km_of`, a soma de km de uma lista de dias (3 lugares), o par `forget_training_log` e `forget_unreached_celebrations` (3), a margem de `.week-symbol` (4), `trip_span` e `week_span`, e as variáveis de instância nas partials da festa.
- Nos testes de navegador, a conexão falsa com o Strava e a atividade de exemplo se repetem em `strava_test.rb` e `map_test.rb`. Juntar num método só.
- Somem na tarefa 6.1: `stat`, `pace`, o link repetido em Rotas e o `.tr` do formulário de caminhada.

### Voltar ao ponto antes da parte 5 do Rumo (origem: construção, 2026-12-29)
As partes 3, 4 e 5 não foram testadas pelo usuário. A tag `rumo-antes-da-parte-5` (commit `045ed88`) marca o app antes da limpeza. Para saber se um problema já existia, abrir esse ponto numa pasta à parte: `git worktree add ../leguas-antes rumo-antes-da-parte-5`.

### Os 13 passos de teste do Rumo foram pulados (origem: decisão do usuário, 2026-12-29)
O usuário decidiu pular os 13 passos (4 da parte 3, 4 da parte 4 e 5 da parte 5) e autorizou o merge do PR #26 sem eles. Um script conferiu os textos e os números esperados em cópias separadas, mas ninguém olhou a aparência das telas nesses roteiros. Os passos continuam abaixo, e as cópias, prontas, para quando ele quiser.

### Teste da parte 3 do Rumo, pulado pelo usuário (origem: construção, 2026-12-29)
A Credencial e a festa única estão construídas e revisadas, mas o usuário ainda não testou. O teste é numa cópia do banco, em 23/1/2027, com 8 caminhadas de exemplo (46,6 km) e sem Strava. A cópia está em `.superpowers/teste-rumo-parte-3/` (só neste computador, fora do git). Não clicar em "Conectar com Strava" nela.

Ligar: `~/Projects/metodo/bin/servidor-teste subir --sessao rumo-3001 --porta 3001 -- ~/Projects/leguas/.superpowers/teste-rumo-parte-3/ligar.sh`. Desligar: `~/Projects/metodo/bin/servidor-teste parar --sessao rumo-3001`. Para recomeçar, com ela desligada, copiar `copia-pronta.sqlite3` por cima de `copia.sqlite3`.

1. Abrir http://localhost:3001 e clicar em "Credencial".
   Esperado: "Faltam 99 dias para a largada", a capa azul com "0 de 16" e "46,6 km", os 16 quadrados vazios e os 4 ensaios por fazer.
2. Em Caminhadas, "Registrar caminhada": 12,5 km, com a data de hoje (23/1/2027).
   Esperado: uma festa só, com a semana 3 e o ensaio de 12 km ("Divisa de Minas").
3. Clicar em "Continuar" e voltar à Credencial.
   Esperado: a festa não aparece de novo, e a insígnia do ensaio está lá, com a data.
4. Controle: abrir Semana e Caminho.
   Esperado: iguais, com a semana 3 marcada como feita.

### Teste da parte 4 do Rumo, pulado pelo usuário (origem: construção, 2026-12-29)
A tela Caminhadas está construída e revisada, mas o usuário ainda não testou. O teste é em outra cópia do banco, em 10/2/2027, com as 17 caminhadas do desenho, as 3 antigas dele e sem Strava. A cópia está em `.superpowers/teste-rumo-parte-4/` (só neste computador, fora do git). Não clicar em "Conectar com Strava" nela. Só uma cópia, a da parte 3 ou a da 4, fica ligada por vez.

Ligar: `~/Projects/metodo/bin/servidor-teste subir --sessao rumo-3001 --porta 3001 -- ~/Projects/leguas/.superpowers/teste-rumo-parte-4/ligar.sh`. Desligar: `~/Projects/metodo/bin/servidor-teste parar --sessao rumo-3001`. Para recomeçar, com ela desligada, copiar `copia-pronta.sqlite3` por cima de `copia.sqlite3`.

1. Abrir http://localhost:3001 e clicar em "Caminhadas".
   Esperado: as semanas 6 a 1, com o total de cada uma (a 6 com 14,5 km). Em 6/2, "Longa da semana" e "Carimbo de Andradas"; em 23/1, "Ensaio de 12 km". No quadro verde, 117,8 km, 17 caminhadas e a mais longa, de 14,5 km.
2. Em "Outras caminhadas", clicar em "Antes de 4 de janeiro".
   Esperado: as 3 caminhadas antigas, de 22, 23 e 24/10/2026.
3. Voltar a Caminhadas, clicar em "Mudar o nome", trocar e salvar.
   Esperado: "Nome atualizado." e o nome novo em "Sua conta".
4. Controle: passar por Semana, Caminho e Credencial.
   Esperado: iguais, sem nenhuma tela escura.

### Teste da parte 5 do Rumo, pulado pelo usuário (origem: construção, 2026-12-29)
A limpeza e as "Peregrinações feitas" estão construídas e revisadas, mas o usuário ainda não testou. O teste é em outra cópia do banco, em 8/5/2027, o dia seguinte ao fim da viagem, com o treino e a viagem completos (666 km), as 3 caminhadas antigas dele e sem Strava. A cópia está em `.superpowers/teste-rumo-parte-5/` (só neste computador, fora do git). Não clicar em "Conectar com Strava" nela. Só uma cópia fica ligada por vez.

Ligar: `~/Projects/metodo/bin/servidor-teste subir --sessao rumo-3001 --porta 3001 -- ~/Projects/leguas/.superpowers/teste-rumo-parte-5/ligar.sh`. Desligar: `~/Projects/metodo/bin/servidor-teste parar --sessao rumo-3001`. Para recomeçar, com ela desligada, copiar `copia-pronta.sqlite3` por cima de `copia.sqlite3`.

1. Abrir http://localhost:3001, na Semana.
   Esperado: "Peregrinação terminada" no topo e no título, 127 km na viagem, 539 km de treino, 17 de 17 semanas, 4 de 4 ensaios e os seis dias da viagem.
2. Clicar em "Ver na Credencial" e, lá, no quadro "Certificado da chegada".
   Esperado: "Peregrinações feitas", com os 16 carimbos do Caminho da Fé; o certificado abre, de 2 a 7 de maio de 2027.
3. Voltar à Credencial e clicar em "Ver as caminhadas".
   Esperado: só as do Caminho da Fé, com a viagem em cima e as semanas 17 a 1 embaixo.
4. Registrar uma caminhada de 5 km com a data de hoje (8/5/2027). Depois, em Caminhadas, no quadro "Outras caminhadas", clicar em "Fora da peregrinação".
   Esperado: ela está lá, e os 666 km do Caminho da Fé não mudam.
5. Controle: na mesma lista, olhar as caminhadas antigas.
   Esperado: as de 22, 23 e 24/10/2026 continuam lá, e nenhuma tela fala em XP, nível, missão ou léguas.

### Caminhada atrasada com a próxima já montada (origem: construção da parte 5 do Rumo, 2026-12-29)
Com outra peregrinação já montada, a do momento passa a ser ela no dia seguinte ao fim da anterior. Uma caminhada dos dias da anterior que chegue depois (do Strava ou à mão) conta nela, mas não faz festa: a festa olha só a do momento. Hoje não acontece, porque só existe o Caminho da Fé. Resolver antes de montar a segunda.

### Antes de montar a segunda peregrinação (origem: revisão da parte 5 do Rumo, 2026-12-29)
- Uma peregrinação sem viagem carrega sem erro e quebra a Semana e a Credencial no dia seguinte ao fim. Recusar ao carregar, em `World.load_all`.
- "Um carimbo em cada parada, do treino até o Santuário." é fixo na Credencial e só vale para o Caminho da Fé.
- `celebrations/_arrival.html.erb` diz "Você chegou ao" fixo: com destino feminino fica errado. O campo `trophy_name` do treino não aparece em tela nenhuma.

### Conteúdo
- Etapa 7 (origem: revisão de 2026-12-28): na viagem, a fase do dia tem de seguir a data (começo da região + número da fase − 1); hoje segue os km.
- Etapa 7 (origem: km oficiais, 2026-12-28): a Planilha 21 da AACF dá 25, 21 e 14 km nos três primeiros dias da viagem; o jogo usa 24, 20 e 14, o menor da faixa. Decidir na spec da viagem se segue a planilha ou o menor da faixa.

### Viagem, para o Guilherme confirmar antes de reservar
- Transporte até Consolação no sábado 1/5 (feriado): a AACF cita só a Auto Viação Cambuí, e não achamos horários. Alternativa: ônibus até Paraisópolis e táxi de lá, a combinar com a pousada (origem: largada em Consolação, 2026-12-28).
- Horário do Santo Sabor, em Consolação, para tirar a credencial no sábado 1/5 ou no domingo cedo.

### Painel (origem: revisão de 2026-12-28, para a etapa 5)
- Quando a busca automática não acha nada novo, "Última busca no Strava" só se atualiza ao recarregar a página. Ideia: devolver o texto no JSON do sync e o controller Stimulus trocar a linha.
- Painel aberto de um dia para o outro: "hoje", "Faltam N dias" e a semana ficam parados, e a busca não roda de novo. Ideia: recarregar quando a aba volta a ficar visível e o dia mudou.
- Passo do roteiro da etapa 2 que só dá para fazer a partir de 4/1 (origem: construção, 2026-12-28): registrar uma caminhada de 50 min e voltar ao painel. Esperado: ela aparece no dia certo e "2 caminhadas de 45 min" passa a "1 de 2".
