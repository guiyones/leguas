# Revisão guiada: achados da etapa 1 do Caminho da Fé (revisar-antes-do-pr etapa e0b30da)
atualizado: 2026-12-28

1. [corrigir: planned_km 520, com teste que soma o plano] Quem cumpre o plano inteiro não chega a Paraisópolis: planned_km 560 (comportamento, alta)
2. [corrigir: longa só a que atinge a sugerida, preferindo a que tem par; atualizar a spec] Qual caminhada é a longa: caminhar mais tira carimbo, e a mais comprida some do contador (comportamento, alta)
3. [corrigir: região conclui ao chegar no fim dela; chefe pendente só deixa a insígnia faltando; frase nova na spec] A região conclui com os 4 chefes, antes de chegar a Paraisópolis (comportamento, alta; depende do 1)
4. [corrigir: comparar km arredondado a 1 casa na longa, no dia seguinte e nos chefes; no de dois dias, na soma] 9,96 km aparece como 10 km e não cumpre a longa de 10 (comportamento, média)
5. [corrigir: ao abrir a Fase, comemoração pendente aparece primeiro; chefe já vencido vai direto para a vitória; painel da etapa 2 segue a mesma regra] "Um chefe apareceu!" só sai depois de salvar uma caminhada (comportamento, média)
6. [corrigir: na Fase, uma linha "Ainda à sua espera" por chefe de fase anterior não vencido, sem prazo] Chefe não vencido some da Fase quando a fase dele acaba (comportamento, média)
7. [corrigir: todas as cidades da fase na cena, com nome e km, mesmo antes de alcançar; sai o ponto do chefe] A cena esconde a cidade do fim da fase atrás do ponto do chefe (comportamento, média)
8. [corrigir: "o sugerido para esta semana é X km", com a soma dos dois dias quando for o caso; atualizar a spec] "Sua longa sugerida ainda é 10 km" engana em semana de alívio e no chefe de dois dias (comportamento, baixa)

Técnicos (corrigidos depois das decisões):
- Mapa revela o chefe antes da semana dele (média); legenda da sugerida falsa quando vale o piso de 10 km (média).
- Rótulos "no mapa" e formatação única de km; "Longa do plano" no Mapa.
- Validação de desafio sem km, de semanas que passam da região seguinte e de planned_km inválido.
- Conta do chefe vai para LongWalkSuggestion; saem scale, tips, load_kg do desafio, complete?, trophies_helper; ajudante único para o mundo de teste; testes repetidos ou vazios.

Para a etapa 7 (docs/pendencias.md): fase da viagem pela data; km e XP que somam depois de Aparecida; chefe do treino some do Mapa em 3/5.
Descartados pelo verificador: max_xp do desafio usar a tabela do WeekProgress; tirar o teste do dia seguinte da longa sugerida.
