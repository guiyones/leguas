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

### Arte provisória (trocar na etapa 4)
Cópias da arte do Vento Austral com o nome das chaves novas, em `app/assets/images/art/`:
- `insignias/`: as 10 fases (`ate_andradas`, `ate_ouro_fino`, `ate_tocos_do_moji`, `ate_consolacao`, `dia_paraisopolis`, `dia_luminosa`, `dia_campista`, `dia_campos_do_jordao`, `dia_pedrinhas`, `dia_aparecida`).
- `bosses/`: `ate_andradas`, `ate_ouro_fino`, `ate_tocos_do_moji`, `ate_consolacao`.
- `stamps/`: os 16 marcos (`andradas`, `serra_dos_lima`, `barra`, `crisolia`, `ouro_fino`, `inconfidentes`, `borda_da_mata`, `tocos_do_moji`, `estiva`, `consolacao`, `paraisopolis`, `luminosa`, `campista`, `campos_do_jordao`, `pedrinhas`, `aparecida`).
- As duas regiões ainda não têm arte de troféu: a tela Troféus mostra só o nome. `trophies/vento_austral.svg` ficou guardada, sem uso.
- O fundo do menu, do mapa e da fase ainda é o das torres da Patagônia.

### Conteúdo
- O certificado da viagem sai sem data de chegada até a etapa 7: a região 2 não tem fim no calendário.
- Etapa 7 (origem: revisão de 2026-12-28): na viagem, a fase do dia tem de seguir a data (começo da região + número da fase − 1); hoje segue os km.
- Etapa 7 (origem: revisão de 2026-12-28): a viagem não tem fim no calendário, então caminhadas depois de Aparecida somam km e XP no certificado e na comemoração.
- Etapa 7 (origem: km oficiais, 2026-12-28): a Planilha 21 da AACF dá 25, 21 e 14 km nos três primeiros dias da viagem; o jogo usa 24, 20 e 14, o menor da faixa. Decidir na spec da viagem se segue a planilha ou o menor da faixa.
- Etapa 7 (origem: revisão de 2026-12-28): em 2/5 o Mapa passa a desenhar só a viagem, e um chefe do treino não vencido some dele.

### Viagem, para o Guilherme confirmar antes de reservar
- Transporte até Consolação no sábado 1/5 (feriado): a AACF cita só a Auto Viação Cambuí, e não achamos horários. Alternativa: ônibus até Paraisópolis e táxi de lá, a combinar com a pousada (origem: largada em Consolação, 2026-12-28).
- Horário do Santo Sabor, em Consolação, para tirar a credencial no sábado 1/5 ou no domingo cedo.

### Redesenho (etapa 3b)
- A tela Mapa só mostra a região atual (hoje, o treino), então as cidades da viagem, como Luminosa, não aparecem nela antes de 2/5; só no painel. O usuário procurou Luminosa ali e não achou (origem: roteiro da etapa 3, 2026-12-28). No mockup da tela nova, mostrar o caminho inteiro, até Aparecida.

### Painel (origem: revisão de 2026-12-28, para a etapa 5)
- Quando a busca automática não acha nada novo, "Última busca no Strava" só se atualiza ao recarregar a página. Ideia: devolver o texto no JSON do sync e o controller Stimulus trocar a linha.
- Painel aberto de um dia para o outro: "hoje", "Faltam N dias" e a semana ficam parados, e a busca não roda de novo. Ideia: recarregar quando a aba volta a ficar visível e o dia mudou.
- Se a busca automática trouxer uma caminhada enquanto uma cidade está aberta na lista do painel, a página recarrega e a cidade se fecha (origem: revisão da etapa 3, 2026-12-28). Ideia: adiar a visita enquanto houver uma cidade aberta.
- Passo do roteiro da etapa 2 que só dá para fazer a partir de 4/1 (origem: construção, 2026-12-28): registrar uma caminhada de 50 min e voltar ao painel. Esperado: ela aparece no dia certo e "2 caminhadas de 45 min" passa a "1 de 2".
