# Revisão guiada: achados da etapa 2 do Caminho da Fé (revisar-antes-do-pr etapa 15e7998)
atualizado: 2026-12-28

1. [corrigir: semana 17 com a longa na segunda; dia seguinte = o dia depois da longa feita; dia já passado vira "por fazer"] O dia sugerido dos desafios sai errado: semana 17, longa fora do sábado, dia já passado (comportamento, alta)
2. [corrigir: "próximo marco, faltam X" só na região em que o viajante está] Quem chega a Paraisópolis antes de 3/5 vê "faltam 24 km" que não baixam (comportamento, média)
3. [corrigir: o interruptor volta ao Menu] "Escrever no Strava", no Menu, joga para o painel (comportamento, baixa)
4. [corrigir: "Os dias da semana 1" e sem marca de semana atual antes do começo] Antes de 4/1 o painel diz "desta semana" e "você está aqui" na semana 1 (comportamento, baixa)
5. [depois: etapa 5] "Última busca" não muda depois da busca automática sem novidade (comportamento, baixa)
6. [depois: etapa 5] Aba aberta de um dia para o outro fica velha (comportamento, baixa)

Técnicos (corrigidos depois das decisões):
- Tamanho de tela emulado vaza entre testes de navegador (média); volta ao painel depois de conectar sem teste.
- World#weeks e World#trip num lugar só; current_landmark em Journey; celebrate_first sem embrulho; celebration_or num lugar só; short_duration em WorkoutHelper; classes sem regra; login repetido num teste.
Descartados pelo verificador: mover as partials do Strava; juntar short_day e suggested_day; trocar o case de phases/_boss.
