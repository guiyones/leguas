# Pendências

## Extensão do Strava

### Próxima etapa
- **Tarefa 8 do plano** (`docs/superpowers/plans/2026-10-28-strava.md`): assinar o Strava, criar o app em strava.com/settings/api, colocar `client_id`, `client_secret` e as chaves de criptografia nas credentials, e fazer a primeira conexão de verdade.
- Na tarefa 8, confirmar que o Strava responde **400** quando o refresh token foi revogado (revogar em strava.com/settings/apps e buscar). O código trata o 400 como desconexão. Se o Strava responder outra coisa, ajustar `Strava::Client#refresh`.

### Ficou para depois (pequeno)
- Quando a busca automática só liga caminhadas, o aviso "Caminhada ligada ao Strava." aparece na próxima página que você abrir, e não na hora.
- `Strava::Client.test_double || Strava::Client.new` se repete em 4 controllers. Juntar num método só.
- A busca automática não é cancelada se você sair da página antes de ela terminar.
- O código OAuth (`code`) aparece no log de desenvolvimento. Dá para filtrar em `filter_parameters`.
- Teste que falta: o caso em que ligar falha e a atividade entra como nova.

### Da revisão de 12/12 (achados 2 e 3)
- Fora do "Buscar agora", o acesso recusado pelo Strava apaga a conexão sem avisar.
- "Buscar agora" responde "Nada novo" quando outra busca ainda está rodando.

## Caminho da Fé (origem: spec de 2026-12-28)
- Celular e app Android: por enquanto, só PC.
- Cobrar desnível nas semanas 13 a 15 pela subida que o Strava informa.

### Voltar ao ponto antes da parte 5 do Rumo (origem: construção, 2026-12-29)
As partes 3 e 4 ainda não foram testadas pelo usuário. A tag `rumo-antes-da-parte-5` (commit `045ed88`) marca o app antes da limpeza. Para saber se um problema já existia, abrir esse ponto numa pasta à parte: `git worktree add ../leguas-antes rumo-antes-da-parte-5`.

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

### Arte provisória (trocar na etapa 4)
Cópias da arte do Vento Austral com o nome das chaves novas, em `app/assets/images/art/`:
- `insignias/`: as 10 fases (`ate_andradas`, `ate_ouro_fino`, `ate_tocos_do_moji`, `ate_consolacao`, `dia_paraisopolis`, `dia_luminosa`, `dia_campista`, `dia_campos_do_jordao`, `dia_pedrinhas`, `dia_aparecida`).
- `bosses/`: `ate_andradas`, `ate_ouro_fino`, `ate_tocos_do_moji`, `ate_consolacao`.
- `trophies/vento_austral.svg` ficou guardada, sem uso.
- O fundo do menu ainda é o das torres da Patagônia.

### Conteúdo
- Etapa 7 (origem: revisão de 2026-12-28): na viagem, a fase do dia tem de seguir a data (começo da região + número da fase − 1); hoje segue os km.
- Etapa 7 (origem: revisão de 2026-12-28): a viagem não tem fim no calendário, então caminhadas depois de Aparecida somam km e XP na comemoração (o certificado já para no dia da chegada). Até a tarefa 5.2 do plano do Rumo, quem completar a viagem depois do dia 7 também terá as datas do certificado e dos carimbos depois do dia 7.
- Etapa 7 (origem: km oficiais, 2026-12-28): a Planilha 21 da AACF dá 25, 21 e 14 km nos três primeiros dias da viagem; o jogo usa 24, 20 e 14, o menor da faixa. Decidir na spec da viagem se segue a planilha ou o menor da faixa.

### Viagem, para o Guilherme confirmar antes de reservar
- Transporte até Consolação no sábado 1/5 (feriado): a AACF cita só a Auto Viação Cambuí, e não achamos horários. Alternativa: ônibus até Paraisópolis e táxi de lá, a combinar com a pousada (origem: largada em Consolação, 2026-12-28).
- Horário do Santo Sabor, em Consolação, para tirar a credencial no sábado 1/5 ou no domingo cedo.

### Painel (origem: revisão de 2026-12-28, para a etapa 5)
- Quando a busca automática não acha nada novo, "Última busca no Strava" só se atualiza ao recarregar a página. Ideia: devolver o texto no JSON do sync e o controller Stimulus trocar a linha.
- Painel aberto de um dia para o outro: "hoje", "Faltam N dias" e a semana ficam parados, e a busca não roda de novo. Ideia: recarregar quando a aba volta a ficar visível e o dia mudou.
- Passo do roteiro da etapa 2 que só dá para fazer a partir de 4/1 (origem: construção, 2026-12-28): registrar uma caminhada de 50 min e voltar ao painel. Esperado: ela aparece no dia certo e "2 caminhadas de 45 min" passa a "1 de 2".
