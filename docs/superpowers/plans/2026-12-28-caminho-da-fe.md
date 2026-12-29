# Léguas rumo ao Caminho da Fé: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** O Léguas vira o painel de treino das 17 semanas para o Caminho da Fé: semanas com data, desafios de caminhada, mapa do ramal real, treinos vindos só do Strava.

**Architecture:** Adapta os modelos que já existem (`World`, `User::Journey`, `User::WeekProgress`) em vez de criar um módulo novo. A semana deixa de ser um trecho de km e passa a ser um intervalo de datas derivado de `starts_on` da região. A posição no mapa é km caminhados × escala da região. Chefes viram feitos independentes, sem trava. Uma página nova (`dashboards#show`) vira a entrada no PC.

**Tech Stack:** Rails 8, SQLite, Hotwire (Turbo + Stimulus por importmap), Tailwind 4, Minitest. Sem gem nova.

**Spec:** `docs/superpowers/specs/2026-12-28-caminho-da-fe-design.md`. Leia inteira antes de começar: este plano não repete as tabelas dela.

**Execução (decisão do Guilherme, 2026-12-28):** um subagente por tarefa, em todas as etapas (`superpowers:subagent-driven-development`). A conversa principal coordena, confere o que volta e roda os testes antes da tarefa seguinte. Modelo de cada subagente pela tabela de `~/.claude/skills/metodo/modelos.md`: Opus nas tarefas com regra do jogo ou Strava (1.1 a 1.5, 5.1 a 5.3); Sonnet só em tarefa mecânica com teste que prova.

## Global Constraints

- TDD sempre: `bin/rails test` (e `bin/rails test:system` a partir da etapa 2). Testes de lógica usam o mundo pequeno de `test/world/`, nunca o conteúdo real.
- Progresso é sempre calculado das caminhadas. Nunca grave posição, XP, carimbo nem longa sugerida.
- Conteúdo do mundo em `config/world/*.yml`, arte em `app/assets/images/art/`. Nada disso vai para o banco.
- Estilo: `STYLE.md` e a skill `convencoes-rails`. Texto em pt-BR, tom de jogo, nunca "falhou" nem "perdeu".
- Datas fixas da spec: região 1 começa em `2027-01-04`; região 2 em `2027-05-03`. Só contam para o jogo caminhadas a partir de `2027-01-04`.
- Regra dos 30 dias: teto = mais longa dos 30 dias anteriores à segunda × `1.15`, arredondado para 0,5 km; piso `10` km; nunca acima do plano.
- Nada é apagado do banco: nem caminhadas antigas, nem tabelas, nem comemorações do mundo antigo.
- Uma etapa por vez. Ao fim de cada etapa: `revisar-antes-do-pr etapa <commit onde a etapa começou>`, depois o roteiro de teste, um passo por mensagem. A próxima etapa só começa com o ok do Guilherme.
- Todo commit vai com push para a branch `caminho-da-fe` (PR de rascunho #26 já aberto).
- Servidor de teste só por `~/Projects/metodo/bin/servidor-teste subir -- bin/dev`; para desligar, `servidor-teste parar`.
- O que ficar para depois vai para `docs/pendencias.md`.

## Review Focus

1. Hoje antes de 2027-01-04 (é o caso durante a construção): nenhuma tela pode quebrar; o painel e a Fase mostram a semana 1 como "começa em 4/1" e XP 0. Teste na Tarefa 1.3 e 2.1.
2. Hoje depois de 2027-05-07 ou em data sem semana (região 2 não tem semanas): `current_week` é `nil` e as telas aguentam. Teste na Tarefa 1.3 e 2.1.
3. Usuário com caminhadas antigas (antes de 4/1) e comemorações do Vento Austral: XP 0, posição 0, comemorações antigas intactas depois de salvar uma caminhada. Teste na Tarefa 1.5.
4. Duas caminhadas no mesmo dia, ou a longa no domingo (o "dia seguinte" cai na semana seguinte): a longa conta, o dia seguinte não. Teste na Tarefa 1.4.
5. Strava devolve mais de 100 atividades em 30 dias, ou falha no meio da paginação: nada é importado pela metade de forma a esconder as demais, e a próxima busca não fica bloqueada pelo intervalo. Teste na Tarefa 5.1 e 5.2.

---

## Mapa de arquivos

| Arquivo | Papel | Etapa |
|---|---|---|
| `config/world/01_rumo_a_paraisopolis.yml`, `02_o_caminho.yml` | Conteúdo novo | 1 |
| `config/world/standby/04_vento_austral.yml` | Mundo antigo guardado (movido) | 1 |
| `app/models/world.rb`, `world/region.rb`, `world/phase.rb`, `world/week.rb`, `world/boss.rb`, `world/challenge.rb` | Datas, escala, chefe com semana | 1 |
| `app/models/user/long_walk_suggestion.rb` (novo) | Regra dos 30 dias | 1 |
| `app/models/user/week_progress.rb`, `user/journey.rb`, `user/training_log.rb`, `user/celebrations.rb` | Jogo por data | 1 |
| `test/world/*.yml`, `test/test_helper.rb`, `test/models/**` | Mundo de teste no formato novo | 1 |
| `app/controllers/dashboards_controller.rb`, `app/views/dashboards/*`, `app/helpers/dashboards_helper.rb` | Painel do PC | 2 |
| `app/models/strava/*`, `app/models/concerns/backdatable.rb`, `app/models/strava/load_parser.rb` (novo) | Strava só leitura, 30 dias | 5 |

---

# Etapa 1: o plano no jogo (até 4/1)

Começa no commit atual da branch. Ao fim, a página da Fase de hoje mostra a semana 1 do plano com datas, e o jogo está zerado.

### Tarefa 1.1: mundo com datas (modelos `World`)

**Files:**
- Modify: `app/models/world.rb`, `app/models/world/region.rb`, `app/models/world/phase.rb`, `app/models/world/week.rb`, `app/models/world/boss.rb`, `app/models/world/challenge.rb`
- Modify: `test/world/01_alpha.yml`, `test/world/02_beta.yml`
- Test: `test/models/world_test.rb`, `test/models/world/week_test.rb`, `test/models/world/boss_test.rb`

**Interfaces (Produces):**
- YAML da região: chaves novas `starts_on` (data ISO, obrigatória, tem de ser segunda-feira) e `planned_km` (opcional).
- YAML da semana: sai `km`. Ficam `short_walks`, `long_walk`, `load` (textos), entra `note` (texto livre de lembrete) e `light: true` para semana de alívio. `challenges` aceita `walks`, `long_walk`, `next_day_walk: { km: }` e ainda `stairs` (sai na etapa 6).
- YAML do chefe: chave nova `week` (número da semana na região). Obrigatória quando a fase tem semanas; em fase sem semanas não se usa, e o chefe aparece no `starts_on` da região (vale para o Beta de teste e para a viagem, na etapa 7).
- `World::Region#starts_on -> Date`, `#planned_km -> BigDecimal | nil`, `#scale -> BigDecimal` (`km / planned_km`, ou `1` sem `planned_km`), `#weeks -> [World::Week]` (todas as das fases, em ordem), `#ends_on -> Date | nil` (véspera do `starts_on` da próxima região).
- `World#starts_on -> Date` (da primeira região), `#region_on(date) -> World::Region | nil` (a última região com `starts_on <= date`; `nil` antes do começo), `#week_on(date) -> World::Week | nil`.
- `World::Week#number` (dentro da fase, como hoje), `#region_number` (1 a 17 na região), `#starts_on`, `#ends_on` (`starts_on + 6`), `#covers?(date)`, `#light?` (do YAML), `#boss?` (o chefe da fase tem `week == region_number`), `#note`. Saem `km`, `start_km`, `end_km`, `landmark`.
- `World::Boss#week -> Integer | nil`, `#appears_on -> Date` (segunda da semana dele; sem `week`, o `starts_on` da região).
- `World::Challenge::KINDS = %i[ long_walk next_day_walk walks stairs ]`; `label` de `next_day_walk`: `"No dia seguinte, #{km} km"`.
- `World::Phase`: sai a validação `weeks.sum == km`. `km` continua sendo km de mapa.

- [ ] **Step 1:** Reescreva `test/world/01_alpha.yml` e `02_beta.yml` no formato novo. Alpha: `starts_on: 2030-01-07`, `planned_km: 60`, fases `a1` (10 km, sem semanas, sem chefe) e `a2` (20 km, 4 semanas, chefe `distance` 12 km com `week: 3`; semana 2 com `next_day_walk: { km: 2 }`; semana 4 com `light: true`). Beta: `starts_on: 2030-02-04`, sem `planned_km`, sem semanas; os dois chefes ficam, sem `week`. Mantenha chaves e marcos que os outros testes usam.
- [ ] **Step 2:** Testes que falham, em `world_test.rb` e `world/week_test.rb`:

```ruby
test "região tem começo, escala e semanas numeradas na região" do
  region = world.region("alpha")
  assert_equal Date.new(2030, 1, 7), region.starts_on
  assert_equal BigDecimal("0.5"), region.scale            # 30 km de mapa / 60 planejados
  assert_equal [ 1, 2, 3, 4 ], region.weeks.map(&:region_number)
  assert_equal Date.new(2030, 2, 3), region.ends_on
  assert_equal 1, world.region("beta").scale
end

test "semana cobre de segunda a domingo" do
  week = world.region("alpha").weeks.second
  assert_equal Date.new(2030, 1, 14), week.starts_on
  assert_equal Date.new(2030, 1, 20), week.ends_on
  assert week.covers?(Date.new(2030, 1, 20))
  assert_not week.covers?(Date.new(2030, 1, 21))
end

test "acha a região e a semana de uma data" do
  assert_nil world.region_on(Date.new(2030, 1, 6))
  assert_equal "alpha", world.region_on(Date.new(2030, 1, 7)).key
  assert_equal "beta", world.region_on(Date.new(2030, 2, 4)).key
  assert_equal 3, world.week_on(Date.new(2030, 1, 23)).region_number
  assert_nil world.week_on(Date.new(2030, 2, 10))   # beta não tem semanas
end

test "chefe aparece na segunda da semana dele" do
  assert_equal Date.new(2030, 1, 21), world.phase("a2").boss.appears_on
end

test "starts_on que não é segunda é inválido" do
  assert_raises(World::Invalid) { World.new([ alpha_data.merge("starts_on" => "2030-01-08") ]) }
end
```

- [ ] **Step 3:** `bin/rails test test/models/world_test.rb test/models/world` → falha.
- [ ] **Step 4:** Implemente as interfaces acima. `World` valida que os `starts_on` das regiões estão em ordem crescente. `World::Boss` valida: fase com semanas exige `week` entre 1 e o número de semanas da região; fase sem semanas não aceita `week`.
- [ ] **Step 5:** Os mesmos testes passam. Os testes de `Journey` e de telas ainda vão quebrar: é esperado até a Tarefa 1.3.
- [ ] **Step 6:** Commit e push: `feat: mundo com semanas por data, escala e chefe com semana`.

### Tarefa 1.2: longa sugerida (regra dos 30 dias)

**Files:**
- Create: `app/models/user/long_walk_suggestion.rb`
- Modify: `app/models/user/training_log.rb`
- Test: `test/models/user/long_walk_suggestion_test.rb`, `test/models/user/training_log_test.rb`

**Interfaces (Produces):**
- `User::TrainingLog#longest_km(range) -> BigDecimal` (0 sem caminhadas; usa todas as caminhadas do usuário, inclusive as anteriores ao começo do jogo).
- `User::LongWalkSuggestion.new(week, log:)`, com `CAP = BigDecimal("1.15")`, `FLOOR_KM = 10`, `WINDOW_DAYS = 30`:
  - `#planned_km` (km do desafio `long_walk` da semana; `nil` se a semana não tem),
  - `#km` (a sugerida),
  - `#capped?` (`km < planned_km`),
  - `#next_day_km` (km do `next_day_walk` × `km / planned_km`, arredondado para 0,5; `nil` se a semana não tem).

- [ ] **Step 1:** Testes que falham (use `travel_to` e `walk_on` do `test_helper`; a janela é `week.starts_on - 30 .. week.starts_on - 1`):

```ruby
# semana com longa planejada de 19 km e dia seguinte de 10 km
test "treino em dia: sugere o plano"        # mais longa do mês 17,5 → teto 20,0 → sugerida 19
test "depois de parado: sugere o teto"      # mais longa do mês 12 → 13,8 → arredonda 14,0; capped? true
test "sem caminhada no mês: piso de 10 km"  # sugerida 10
test "mais longa curta: piso de 10 km"      # mais longa 6 → 6,9 → 10
test "plano abaixo do piso não sobe"        # planejada 8 km → sugerida 8 (nunca acima do plano)
test "dia seguinte cai na mesma proporção"  # sugerida 14 de 19 → 10 × 14/19 = 7,37 → 7,5
test "caminhada do próprio dia da segunda não entra na janela"
```
Cada teste afirma `suggestion.km`, e os dois últimos também `next_day_km` e a janela.

- [ ] **Step 2:** Rode e veja falhar. **Step 3:** Implemente. Arredondamento para 0,5: `(valor * 2).round / BigDecimal(2)` (dividir por inteiro truncaria). **Step 4:** Passa.
- [ ] **Step 5:** Commit e push: `feat: longa sugerida pela mais longa dos últimos 30 dias`.

### Tarefa 1.3: jornada por data, chefes sem trava

**Files:**
- Modify: `app/models/user/journey.rb`, `app/models/user/week_progress.rb` (só a assinatura; as regras são da 1.4), `test/test_helper.rb`
- Test: `test/models/user/journey_test.rb` (reescrever os casos de trava e de semana)

**Interfaces (Produces), em `User::Journey`:**
- Só entram no jogo as datas `>= world.starts_on`. `total_km` = km reais desde então.
- `progress_km(region) -> BigDecimal`: `min(km caminhados nas datas da região × region.scale, region.km)`.
- `position_km`: soma, região a região, de `region.km` se a região seguinte já começou (`Date.current >= region.next.starts_on`), senão `progress_km(region)` e para.
- `current_region` = `world.region_on(Date.current) || world.regions.first`. `current_phase` = a fase cuja semana cobre hoje; sem semana, a primeira fase não concluída da região atual (ou a última). `current_week` = `world.week_on(Date.current)`, ou a primeira semana do mundo se hoje é antes do começo, ou `nil`.
- `started?` = hoje `>= world.starts_on` (as telas usam para o estado "começa em 4/1").
- `boss_appeared_on(phase)` = `boss.appears_on` se já chegou. `boss_defeated_on(phase)` = primeira data `>= appears_on` em que `boss.defeated_on?(date, log:, since: appears_on)`. Chefes independentes entre si. `boss_status` continua `:hidden | :waiting | :defeated`.
- `phase_completed?(phase)`: com chefe, chefe derrotado; sem chefe, `progress_km` da região alcançou o fim da fase.
- Marco alcançado: pelo `progress_km` da região dele, não por `position_km` (o salto de 3/5 não carimba cidades puladas).
- `week_progress(week)`: caminhadas das datas da semana + `User::LongWalkSuggestion`.
- `xp`: como hoje, mas missões e escada contam só de `world.starts_on` em diante.
- Saem: `banked_km`, `landmark_conquered?`, o `gate` do replay, `week_at`. Remova os usos em `journals/show`, `maps/_phase`, `phases/*`, `maps_helper`, `celebrations/_week.html.erb` (que chama `week.landmark`: passa a falar da semana e das datas) e `app/models/strava/game_line.rb` (tire a parte do marco da semana; o arquivo todo sai na etapa 5). Onde havia carimbo dourado fica o carimbo comum; onde havia "km guardados" não fica nada.
- `test_helper`: `travel_whole_world` passa a viajar no tempo por data (uma caminhada por dia a partir de `world.starts_on`), derruba cada chefe depois que ele aparece e aguenta fase sem chefe (as da região 2 real não têm). `walk_on` aceita `on:` (data absoluta) além de `days_ago`.

- [ ] **Step 1:** Testes que falham (mundo de teste; `travel_to` para cada cenário):

```ruby
test "antes do começo: nada conta e a semana 1 espera"          # hoje 2030-01-01, caminhada de 9 km ontem → total_km 0, xp 0, current_week.region_number 1, started? false
test "km move o viajante em escala"                              # 2030-01-10, 12 km desde 7/1 → position_km 6 (escala 0,5)
test "posição para no fim da região e salta quando a próxima começa"  # 80 km em alpha → 30; em 2030-02-04 sem ter chegado → 30 também
test "marco pulado pelo salto fica sem carimbo"                  # reached_milestones não inclui landmark:a2_mark
test "chefe perdido não segura o viajante nem os outros"         # sem os 12 km: posição continua andando, boss_status :waiting
test "chefe cai depois da semana dele"                           # 12 km em 2030-01-30 → boss_defeated_on == essa data, phase_completed? true
test "feito antes de o chefe aparecer não derruba"               # 12 km em 2030-01-15 → :hidden até 21/1, depois :waiting
test "fase atual é a do calendário"                              # 2030-01-23 → fase a2 mesmo com o chefe derrotado ou não
test "depois da última semana current_week é nil"                # 2030-02-10
test "caminhada cai na semana da data dela"                      # week_progress das semanas 1 e 2 recebem as caminhadas certas
```

- [ ] **Step 2:** Falha. **Step 3:** Implemente. **Step 4:** `bin/rails test test/models` passa.
- [ ] **Step 5:** Rode `bin/rails test`. Conserte os testes de controller e as views que usavam o que saiu, sem mudar comportamento além do listado. Registre no commit quantos testes havia antes e depois.
- [ ] **Step 6:** Commit e push: `feat: jornada por calendário, posição em escala e chefes sem trava`.

### Tarefa 1.4: desafios da semana e carimbo

**Files:**
- Modify: `app/models/user/week_progress.rb`, `app/views/phases/_challenges.html.erb`, `app/views/phases/show.html.erb`
- Test: `test/models/user/week_progress_test.rb`, `test/controllers/phases_controller_test.rb`

**Interfaces (Produces):**
- `User::WeekProgress.new(week, walks:, stair_sessions:, suggestion:)`.
- Papéis: `long_walk` = a caminhada de mais km da semana (empate: a primeira). `next_day_walk` = a de mais km do dia seguinte ao da longa, se esse dia está na semana. As demais contam em `walks` se `duration_s >= min_minutes * 60`.
- `done?(long_walk)`: a longa tem `km >= suggestion.km`. `done?(next_day_walk)`: a longa está feita e a do dia seguinte tem `km >= suggestion.next_day_km`. Nenhum desafio olha `load_kg`.
- `conquered?` = `complete?` (sai o `finished:`). `xp_per`: `long_walk` 30, `next_day_walk` 30, `walks` 15, `stairs` 15; carimbo 50.
- `#suggestion` exposto para as telas.

- [ ] **Step 1:** Testes que falham:

```ruby
test "longa vale em qualquer dia da semana"
test "longa abaixo da sugerida não conta"
test "dia seguinte só conta no dia logo depois da longa"
test "longa no domingo: o dia seguinte fica fora da semana e não conta"
test "segunda caminhada comprida conta nas caminhadas da semana"
test "a longa e a do dia seguinte não contam nas caminhadas da semana"
test "duas caminhadas no mesmo dia: só a maior é a longa"
test "carimbo sai quando todos os desafios estão feitos"
test "desafio de longa usa a sugerida quando ela é menor que o plano"
```
- [ ] **Step 2:** Falha. **Step 3:** Implemente.
- [ ] **Step 4:** Tela da Fase (`_challenges`): cabeçalho `Semana <region_number> de <total da região> · <d/m> a <d/m>`; antes do começo, `começa em 4/1`; em semana de alívio, `· alívio`. Linha da longa: `Longa de <sugerida> km`; quando `capped?`, legenda `plano: <planejada> km; sugerida pela sua mais longa do mês`. Abaixo dos desafios: `Mochila: <load>` e o `note` da semana. Teste de controller afirma esses textos para a semana 1 do mundo de teste.
- [ ] **Step 4b:** O chefe na Fase (`phases/show.html.erb`, `_boss.html.erb`, `_scene.html.erb`). Hoje o painel do chefe só aparece quando não há semana, e os textos falam em km até o chefe. Passa a ser: os desafios da semana aparecem sempre que há semana, e o chefe da fase aparece junto, conforme o estado:
  - `:hidden`: uma linha, `O chefe desta fase aparece na semana <N>, em <d/m>`.
  - `:waiting`: o painel do chefe com nome e feito, sem prazo. Se o feito está acima do que a semana pede, o aviso da spec: `O chefe pede <feito>; sua longa sugerida ainda é <km> km. Ele espera.` Condição: chefe `distance` com `boss.km > suggestion.km`; chefe `consecutive_days` com `boss.km > suggestion.km + (suggestion.next_day_km || 0)`. Sem semana atual (ou semana sem longa), sem aviso.
  - `:defeated`: `Chefe vencido em <d/m>`.
  Saem os textos "O chefe da fase aparece em X km", o "km X" do ponto do chefe na cena e o uso de `banked_km`. Exponha a condição do aviso num método só (`User::Journey#boss_out_of_reach?(phase)`), que o painel da etapa 2 reusa. Testes de controller: um por estado, mais o do aviso.
- [ ] **Step 5:** Passa. Commit e push: `feat: desafios da semana por data, com longa sugerida`.

### Tarefa 1.5: conteúdo do Caminho da Fé, jogo zerado

**Files:**
- Create: `config/world/01_rumo_a_paraisopolis.yml`, `config/world/02_o_caminho.yml`
- Move: `config/world/01_vento_austral.yml` → `config/world/standby/04_vento_austral.yml`
- Modify: `app/models/user/celebrations.rb`, `test/models/world_content_test.rb`, `CLAUDE.md` (linha do visual e da spec)
- Create (cópias): arte para as chaves novas em `app/assets/images/art/{insignias,bosses,stamps}/`
- Test: `test/models/user/celebrations_test.rb`, `test/models/world_content_test.rb`

**Decisões de conteúdo (da spec, não mude):**
- Região 1: `key: rumo_a_paraisopolis`, `starts_on: 2027-01-04`, `planned_km: 560`. Fases, com km de mapa e marcos (`at_km` dentro da fase):
  - `ate_andradas` (32): `andradas` 32. Chefe `distance` 12 km, `week: 3`.
  - `ate_ouro_fino` (42): `serra_dos_lima` 16, `barra` 22, `crisolia` 36, `ouro_fino` 42. Chefe `consecutive_days`, `days: 2`, `km: 24`, `load_kg: 0`, `week: 7`.
  - `ate_tocos_do_moji` (48): `inconfidentes` 10, `borda_da_mata` 30, `tocos_do_moji` 48. Chefe `consecutive_days`, 2 dias, 33 km, `week: 11`.
  - `ate_paraisopolis` (62): `estiva` 22, `consolacao` 41, `paraisopolis` 62. Chefe `consecutive_days`, 2 dias, 46 km, `week: 15`.
- As 17 semanas: tabela "Desafios de cada semana" da spec, linha a linha. Semanas 4, 8, 12, 16 e 17 com `light: true`. O `note` de cada semana traz o que a spec manda mostrar como texto (coluna "Observação" e "Durante a semana" do relatório `~/Projects/reports/Caminho da Fé Paraisópolis Aparecida.md`, seção "Dezessete semanas…"), sem a força.
- Região 2: `key: o_caminho`, `starts_on: 2027-05-03`, sem `planned_km`. Cinco fases sem semanas e sem chefe: `dia_luminosa` (24), `dia_campista` (20), `dia_campos_do_jordao` (14), `dia_pedrinhas` (28), `dia_aparecida` (20), cada uma com um marco na cidade de chegada (`luminosa`, `campista`, `campos_do_jordao`, `pedrinhas`, `aparecida`) no km final e uma linha de `story`.
- Nomes de fases, insígnias e chefes, e as `story` (uma ou duas frases, fatos reais): por sua conta, no tom do `STYLE.md`. Chaves novas de propósito, para não colidir com comemorações antigas.

- [ ] **Step 1:** `world_content_test.rb`, reescrito:

```ruby
test "região 1 tem 17 semanas de 4/1 a 2/5/2027" do
  weeks = World.current.region("rumo_a_paraisopolis").weeks
  assert_equal 17, weeks.size
  assert_equal Date.new(2027, 1, 4), weeks.first.starts_on
  assert_equal Date.new(2027, 5, 2), weeks.last.ends_on
end
test "longas do plano"            # [10, 11, 12, 10, 13, 14.5, 16, 12, 17.5, 19, 21, 15, 23, 25, 26, 15, 10]
test "dia seguinte só da semana 6 em diante"  # {6=>6, 7=>8, 9=>10, 10=>10, 11=>12, 13=>15, 14=>18, 15=>20}
test "mapa da região 1 tem 184 km e fases em 32, 74, 122 e 184"
test "chefes nas semanas 3, 7, 11 e 15"
test "região 2 começa em 3/5/2027 com 5 fases somando 106 km"
test "toda chave de fase, chefe e marco tem arte"   # art_path_for(...).exist? para insignias, bosses e stamps
test "nenhum desafio exige peso de mochila"
```
- [ ] **Step 2:** Falha. **Step 3:** Escreva os dois YAML e mova o antigo. Para a arte, copie SVGs existentes para os nomes novos (a arte nova é a etapa 4) e anote em `docs/pendencias.md` quais são provisórios.
- [ ] **Step 4:** Comemorações antigas. Teste que falha em `celebrations_test.rb`:

```ruby
test "salvar caminhada não apaga comemoração de outro mundo" do
  user.celebrations.create!(key: "phase:primeiros_passos")   # chave do Vento Austral
  user.celebrations.create!(key: "landmark:a1_mark")          # do mundo atual, não alcançado
  user.forget_unreached_celebrations
  assert user.celebrations.exists?(key: "phase:primeiros_passos")
  assert_not user.celebrations.exists?(key: "landmark:a1_mark")
end
```
Implemente: `forget_unreached_celebrations` só apaga chaves que `Achievement.find(key)` resolve no mundo atual.
Títulos (`title:*`) são a exceção combinada: valem em qualquer mundo, então com o jogo zerado a marca de "já comemorado" deles é apagada e o título volta a ser comemorado quando for reconquistado. Acrescente o caso ao teste (`title:` não alcançado é apagado) e um comentário de uma linha no método.
- [ ] **Step 4c:** Troféus (`trophies/show.html.erb`, `_trophy.html.erb`, `trophies_helper.rb`, `trophies_controller.rb`). A tela está presa ao Vento Austral (nome fixo, placa com 6 encaixes, "Troféu das Três Torres"). Até a arte nova (etapa 4): um bloco por região, com o título `region.trophy_name`; a placa em SVG com encaixes não é desenhada; a lista de insígnias mostra todas as fases da região, as conquistadas com a arte e a data (`boss_defeated_on`, omitida em fase sem chefe) e as outras como "ainda não conquistada"; o certificado usa `region.name` e só aparece para região concluída. `art/trophies/vento_austral.svg` fica no lugar, sem uso. Testes de controller: a página abre com 9 fases, com fase sem chefe concluída e sem nenhuma insígnia.
- [ ] **Step 5:** `bin/rails test` inteiro verde. Atualize o `CLAUDE.md` do projeto (spec vigente, "só PC", "o jogo conta de 4/1/2027").
- [ ] **Step 6:** Commit e push: `feat: mundo do Caminho da Fé com as 17 semanas do plano`.

**Roteiro de teste (etapa 1):**
1. Abra o Léguas e vá em Fase.
   Esperado: "Semana 1 de 17 · 4/1 a 10/1", com "começa em 4/1", os desafios "Longa de 10 km" e "2 caminhadas de 45 min", e "Mochila: 2–3 kg".
2. Olhe o nível e o XP no topo.
   Esperado: nível inicial e 0 XP, mesmo com as caminhadas antigas no histórico.
3. Abra o Mapa.
   Esperado: a região "Rumo a Paraisópolis" com as 4 fases e o viajante no começo. (A lista de cidades, de Águas da Prata até Aparecida, vem no painel, na etapa 2.)
4. Registre uma caminhada de hoje pela tela antiga (por exemplo 5 km) e volte à Fase.
   Esperado: ela aparece no Histórico, mas XP e posição continuam em zero, porque o jogo só conta de 4/1.
5. Controle: abra Troféus, Diário e Histórico.
   Esperado: abrem sem erro. Troféus mostra as duas regiões com as insígnias ainda não conquistadas; as caminhadas antigas continuam no Histórico.

---

# Etapa 2: o painel do PC (até 4/1)

### Tarefa 2.0: ambiente dos testes de navegador

- [ ] Os 14 testes de sistema dão `Selenium::WebDriver::Error::InvalidArgumentError: * is not a valid URL` (Chrome 159), já no `main`. Rode `bin/rails test:system`, ache a causa (suspeita: opção de linha de comando do driver em `test/application_system_test_case.rb` ou versão do `selenium-webdriver`) com a skill `superpowers:systematic-debugging` e conserte. Se em 1 hora não sair, registre em `docs/pendencias.md` o que foi tentado e siga: os testes de controller cobrem o painel.
- [ ] Commit e push: `fix: testes de sistema voltam a abrir o navegador`.

### Tarefa 2.1: página do painel

**Files:**
- Create: `app/controllers/dashboards_controller.rb`, `app/views/dashboards/show.html.erb`, `_week.html.erb`, `_days.html.erb`, `_map.html.erb`, `_weeks.html.erb`, `_topbar.html.erb`, `app/helpers/dashboards_helper.rb`
- Modify: `config/routes.rb` (`resource :dashboard, only: :show`; `root "dashboards#show"`), `app/views/layouts/application.html.erb` (layout largo quando `@wide`), `app/assets/tailwind/components.css`
- Test: `test/controllers/dashboards_controller_test.rb`, `test/system/dashboard_test.rb`

**Referência visual:** `docs/superpowers/specs/assets/2026-12-28-painel/semana-em-foco.html` (abra no navegador). Disposição: esquerda larga com Semana em cima e Dias embaixo; direita com o Mapa em lista vertical; embaixo, largura toda, as 17 semanas. Use as classes e cores que já existem (`panel`, `eyebrow`, `btn-game`, tokens de `application.css`); só crie classe nova para o que não existir.

**Conteúdo de cada bloco (da spec, seção "O painel do PC"):**
- Topo: `Faltam N dias para a largada` (até `starts_on` da última região; no dia e depois, some), situação do Strava reaproveitando `menus/_strava` sem o checkbox de escrita, links para Fase, Mapa, Diário, Troféus, Histórico e Perfil no lugar da navegação de baixo.
- Semana: mesmo conteúdo da Tarefa 1.4, com o estado de cada desafio (`feito`, `1 de 2`, ou o dia previsto).
- Dias: segunda a domingo da semana atual; em cada dia, as caminhadas (`km · tempo`); hoje destacado; dias futuros vazios.
- Mapa: todos os marcos das duas regiões em lista; o próximo marco e os já alcançados marcados; `Você andou X km` com os km reais (`journey.total_km`); a região 2 com a data de cada dia.
- 17 semanas: uma coluna por semana com a longa do plano (altura proporcional), alívio em tom escuro, semana de chefe marcada, semana atual com contorno, selo nas que têm carimbo; no fim, a coluna da viagem.
- `data-controller="strava-sync"` na página, como na Fase, e tire-o do Menu e da Fase para não buscar duas vezes.
- Depois de conectar, desconectar ou "Buscar agora", o usuário volta ao painel: troque `menu_path` por `root_path` em `strava/syncs_controller.rb`, `strava/authorizations_controller.rb` e `strava/connections_controller.rb`, e nos testes deles.
- Aviso do chefe fora de alcance (Tarefa 1.4, Step 4b) também no bloco Semana.
- Comemoração pendente aparece antes do painel, como na Fase: redireciona para `celebration_path`, e o aviso de XP vai junto.

- [ ] **Step 1:** Testes de controller que falham (mundo de teste, `travel_to`):

```ruby
test "painel é a página inicial"                       # get root_path → 200, seleciona [data-testid=dashboard]
test "mostra a semana pela data de hoje"               # 2030-01-16 → "Semana 2 de 4"
test "antes do começo mostra a semana 1 esperando"     # 2030-01-01 → "começa em 7/1"
test "depois da última semana não quebra"              # 2030-02-10 → 200, sem bloco de desafios, com mapa e faixa
test "mostra a caminhada no dia certo"                 # caminhada de 5,2 km na terça → dentro de [data-day="2030-01-15"]
test "conta os dias para a largada"                    # 2030-01-16 → "Faltam 19 dias" (até 2030-02-04)
test "avisa quando a longa foi reduzida"               # cenário capped → "plano: … km"
test "sem Strava ligado mostra o botão de conectar"
test "Buscar agora volta para o painel"                # post strava_sync_path(force: 1) → redirect root_path
test "avisa quando o chefe está acima da longa sugerida"
```
- [ ] **Step 2:** Falha. **Step 3:** Implemente. O controller só monta `@journey`, `@week`, `@week_progress`; contas de apresentação ficam no helper. **Step 4:** Passa.
- [ ] **Step 5:** Teste de sistema: em 1366×768 e 1920×1080, os quatro blocos aparecem sem rolagem horizontal e a Semana fica acima da dobra. (Se a Tarefa 2.0 não resolveu o ambiente, pule e registre.)
- [ ] **Step 6:** Suba o servidor de teste, abra o painel, tire um print em 1366×768 e compare com a referência. Mande o print ao Guilherme junto com o roteiro.
- [ ] **Step 7:** Commit e push: `feat: painel do PC com a semana em foco`.

**Roteiro de teste (etapa 2):**
1. Abra o Léguas no PC.
   Esperado: abre direto no painel, com "Faltam N dias para a largada" no topo.
2. Olhe o bloco da esquerda.
   Esperado: "Semana 1 de 17", os desafios da semana e, embaixo, os sete dias de segunda a domingo.
3. Olhe a direita e a faixa de baixo.
   Esperado: a lista de cidades até Paraisópolis e depois até Aparecida; 17 barras com a longa de cada semana, com as de alívio e as de chefe diferentes das outras.
4. Só a partir de 4/1 (antes disso o jogo não conta a caminhada): registre pela tela antiga uma caminhada de 50 min e volte ao painel.
   Esperado: ela aparece no dia certo e "caminhadas da semana" passa a 1 de 2.
   Se a etapa terminar antes de 4/1, este passo fica pendente e não segura a etapa 3; ele é feito no primeiro treino. Até lá, os testes automáticos cobrem a marcação.
5. Controle: clique em Fase, Mapa, Diário e Troféus pelos links do topo.
   Esperado: todas abrem como antes.

---

# Etapa 3: o mapa de verdade (enquanto ele não assina o Strava)

### Tarefa 3.1: km oficiais e histórias

**Files:** `config/world/01_rumo_a_paraisopolis.yml`, `config/world/02_o_caminho.yml`, `docs/fontes-do-mundo.md` (novo), `test/models/world_content_test.rb`, `app/views/dashboards/_map.html.erb`, `app/views/maps/*`

- [ ] Confira os trechos de Águas da Prata a Paraisópolis na planilha oficial mais recente da AACF (Planilha 15, Ramal Principal Águas da Prata, edição 19.3, de 31/12/2026, em caminhodafe.com.br) e os de Paraisópolis a Aparecida na Planilha 21 (edição 19.3). Corrija `km` e `at_km` no YAML. Se o total da região 1 mudar, ajuste os testes de conteúdo; as fases continuam terminando em Andradas, Ouro Fino, Tocos do Moji e Paraisópolis.
- [ ] Escreva a `story` de cada marco da região 1 (2 a 3 frases, fato real, com a fonte anotada em `docs/fontes-do-mundo.md`: marco, fato, link). Nada inventado: sem fonte, a história fala só do trecho (distância, relevo).
- [ ] Marcos da região 2: acrescente os campos `sleep`, `support` e `altitude` (textos curtos) com o que o relatório traz nas seções "Terça é o dia da serra…" e "Luminosa, Campista e a sexta em Aparecida lotam primeiro". `World::Landmark` ganha os três leitores (opcionais).
- [ ] Painel: cada cidade da lista abre a história dela e, nas da região 2, as três dicas; o próximo marco mostra uma linha da história sem clicar. Mapa (`maps/_phase.html.erb`): marco não alcançado deixa de aparecer como "???" e mostra nome e história, sem o carimbo. A página do Mapa continua desenhando só a região atual.
- [ ] Testes: todo marco tem `story`; todo marco da região 2 tem `sleep` e `support`; as telas mostram a dica de Luminosa.
- [ ] Commit e push: `feat: mapa com km oficiais, histórias e dicas do Caminho`.

**Roteiro de teste (etapa 3):**
1. No painel, olhe a lista de cidades e clique em Andradas.
   Esperado: os km conferidos e a história da cidade. No Mapa, ao abrir uma fase, as cidades dela aparecem com nome e história (hoje as não alcançadas aparecem como "???"; passam a aparecer com nome, e só o carimbo fica para quando ele chegar).
2. No painel, na lista de cidades, clique em Luminosa.
   Esperado: onde dormir, o trecho sem apoio e a altitude, como no relatório.
3. No painel, olhe o bloco do mapa.
   Esperado: o próximo marco com uma linha da história dele.
4. Controle: a semana e os desafios do painel continuam iguais aos de antes.
   Esperado: nada mudou neles.

---

# Etapa 3b: a cara de peregrinação

Decisão do Guilherme em 2026-12-28: "quero tirar toda essa temática Léguas e voltar para peregrinação, que quero fazer mais várias depois". A base é o app centrado na peregrinação (plano, mapa, caminhadas, viagem), com alguma gamificação junto. Vem logo depois da etapa 3 e absorve a antiga etapa 6b ("as outras telas no estilo do painel"), para cada tela ser redesenhada uma vez só.

- [x] **3b.1 Desenho:** com `superpowers:brainstorming`. Proposta do que fica do jogo, do que sai e com que nome, e mockups renderizados de antes e depois do painel e das outras telas (Fase, Mapa, Diário, Troféus, Histórico, Menu, Perfil), em artifact com link, uma decisão por mensagem. Nome novo do app decidido por ele.
  - **Decidido em 2026-12-28, o que fica do jogo:** o carimbo de cada cidade, o carimbo da semana cumprida, os 4 chefes como "ensaios" (uma caminhada só cada: 12, 16, 21 e 28 km, nas semanas 3, 7, 11 e 15; mudado por ele em 2026-12-28, antes eram 12, 24, 33 e 46 km), a festa quando sai um carimbo e o certificado da chegada.
  - **Insígnia do ensaio, decidido em 2026-12-28:** cada um dos 4 ensaios ganha um desenho próprio, no mesmo mockup dos 16 carimbos, antes da parte 3.
  - **O que sai:** XP, níveis e títulos, insígnias e troféus, a missão do dia, a contagem em léguas e o nome Léguas.
  - **Molde do painel e da credencial** (a credencial junta Diário e Troféus): https://claude.ai/artifact/UnFveKaCNy6HLPJWZMqUmS
  - **Nome novo do app, decidido em 2026-12-28:** Rumo, com a seta amarela no desenho ao lado do nome e a peregrinação do momento embaixo ("Caminho da Fé, 2027"). Mockup (o primeiro topo): https://claude.ai/artifact/5gTQiyAajqieASG7z7BEwF
  - **Próximas peregrinações, decidido em 2026-12-28:** cada uma traz rota e plano de treino próprios (cidades, semanas até a largada, dias da viagem e credencial), montados juntos numa sessão quando ele decidir a próxima. Sem tela de cadastro por enquanto.
  - **Peregrinação terminada, decidido em 2026-12-28:** fica guardada na tela Credencial, em "Peregrinações feitas", com os carimbos e as datas, o certificado, os números e o link para as caminhadas dela. Semana e Caminho ficam só para a peregrinação do momento. Mockup aprovado: https://claude.ai/artifact/EFr1SysuKdZ8BF7qbcLpFC
  - **Tela Caminho, decidido em 2026-12-28:** junta Mapa e Fase numa tela só, com a rota inteira até Aparecida, o quadro da cidade escolhida (história, onde dormir, apoio e relevo) e embaixo os quatro trechos do treino e os dias da viagem. Os itens da semana ficam só na tela Semana. Mockup aprovado: https://claude.ai/artifact/XiuhS52WeUyB4dFWnS6zB1
  - **Tela Caminhadas, decidido em 2026-12-28:** junta Histórico, Menu e Perfil. Caminhadas por semana, com o que cada uma cumpriu; ao lado, os totais, as de antes de 4/1, o Strava e a conta. Registrar, Editar e Excluir ficam no app até a etapa 6. Mockup aprovado: https://claude.ai/artifact/7mULiHMZDyKS7d34EBDoU9
  - **Construção, decidido em 2026-12-28:** uma tela por vez, em cinco partes (nome, cores, menu e Semana; Caminho; Credencial; Caminhadas; limpeza e várias peregrinações), e ele testa cada parte antes da próxima. Spec: `docs/superpowers/specs/2026-12-28-rumo-design.md`.
- [x] **3b.2 Spec e plano:** uma spec curta própria com o que ele escolher, incluindo como o app guarda várias peregrinações (rota, plano de treino, dias da viagem e credencial de cada uma), e as tarefas da construção acrescentadas aqui. Nada é construído antes do ok dele na spec.
- [ ] **3b.3 Construção:** plano próprio, em cinco partes: `docs/superpowers/plans/2026-12-28-rumo.md`. Das etapas 5.1 e 6.1 abaixo, sai o que ele já faz (escrita no Strava, missão, XP, Fase e Menu); onde o texto disser Léguas, Histórico ou painel, leia Rumo, Caminhadas e Semana.

O que muda nas etapas seguintes depende dessa spec: a etapa 4 (arte) perde o que sair do jogo, a 6 tira o que sobrar dele, e a 7 usa os dias da viagem. As telas de registrar caminhada e a escada não são redesenhadas: saem na etapa 6.

---

# Etapa 3c: largada em Consolação

Decisão do Guilherme em 2026-12-28: "deixa Consolação então, que eu quero andar um pouco mais". A viagem passa de 106 km em 5 dias para 127 km em 6 dias. Nada foi mudado no app ainda.

- **Sábado 1/5 (feriado):** viagem até Consolação e noite lá. A credencial sai no Santo Sabor, em Consolação (ligar antes; a página da AACF não dá horário).
- **Domingo 2/5:** Consolação a Paraisópolis, 21 km. É o novo primeiro dia; a noite em Paraisópolis já estava prevista.
- **Segunda 3/5 a sexta 7/5:** iguais (24, 20, 14, 28 e 20 km), com chegada em Aparecida em 7/5.
- **Treino:** as 17 semanas ficam iguais. Na última, o descanso passa de sábado 1/5 para sexta 30/4. A subida da serra, na terça, vira o terceiro dia seguido.

Quando: de preferência antes de 4/1, quando o jogo começa a contar, porque a posição no mapa é calculada da escala do treino e mudaria de lugar depois.

**Desenho (3c.1), decidido em 2026-12-28.** Ele escolheu a opção A ("pode ser A"): o treino termina em Consolação, na semana 17, e a viagem sai dali. A opção B, terminar em Paraisópolis e voltar para Consolação na largada, repetia o trecho no mapa.

- Região 1, "Rumo a Consolação": 161 km de mapa (fases em 30, 72, 120 e 161). Os 520 km planejados ficam.
- Região 2: começa em 2/5, com 6 dias (21, 24, 20, 14, 28 e 20 km, 127 no total). O dia novo é "Dia de Paraisópolis".
- A viagem começa num domingo: só a região com semanas de treino precisa começar na segunda.
- A semana 17 vai de 26/4 a 1/5. O domingo 2/5 já conta para a viagem, e os desafios da semana não mudam.
- As dicas de dormir em Consolação (sábado 1/5) entram no treino; as de Paraisópolis passam para o dia 1, com apoio e relevo.
- Chaves novas: região `rumo_a_consolacao`, fase `ate_consolacao`, fase `dia_paraisopolis`. Pode trocar porque nada do jogo começa antes de 4/1.
- Insígnia do dia novo: provisória, repetida como as outras da viagem, até a etapa 3b.

- [x] **3c.2 Regra do calendário**, com teste.
- [x] **3c.3 Mundo**, arte provisória, fontes e testes de conteúdo.
- [x] **3c.4 Documentos:** spec, `CLAUDE.md` e a etapa 7.
- [x] **3c.5** Revisão, correções e cartões.

**Roteiro de teste** (tudo na tela do Painel):
1. Olhe a contagem para a largada, no alto.
   Esperado: a largada é em "dom 2/5".
2. No quadro do mapa à direita, veja o fim da lista e clique em Consolação.
   Esperado: "chegada na semana 17, largada em 2/5", com a credencial e onde dormir no sábado 1/5.
3. Clique em Paraisópolis.
   Esperado: "dom 2/5, 21 km", com a Verissimu's em destaque, o apoio no trecho e o relevo.
4. Olhe a última barra do quadro das 17 semanas.
   Esperado: "127 km" e "viagem, 2/5 a 7/5".
5. Controle: olhe a semana 1 e as cidades depois de Paraisópolis.
   Esperado: longa de 10 km e 2 caminhadas de 45 min; Luminosa continua "seg 3/5, 24 km" e Aparecida "sex 7/5, 20 km".

---

# Etapa 4: arte nova (enquanto ele não assina o Strava)

**Cancelada em 2026-12-28.** Os 16 carimbos e as 4 insígnias dos ensaios são feitos na parte 3 da etapa 3b; o resto da arte sai do app. O texto abaixo fica só como registro.

A arte é decisão dele. Antes de produzir, a skill `superpowers:brainstorming` com mockup renderizado (regra dele: imagem de verdade, com link).

- [ ] **4.1 Proposta:** um mockup com 1 insígnia, 2 carimbos de cidade, 1 chefe e o selo da semana, no estilo de `docs/superpowers/specs/2026-10-21-visual-crepusculo-austral-design.md`, com tema do Caminho (seta amarela, serra, Basílica). Mande o link e espere o ok.
- [ ] **4.2 Produção:** com o ok, os SVG definitivos no lugar das cópias provisórias da Tarefa 1.5: 10 insígnias (4 fases do treino e 6 dias), 4 chefes, 16 carimbos de cidade, e os dois troféus (placa com 4 encaixes para o treino e com 6 para a viagem), com as insígnias que faltam em silhueta. `TrophiesHelper::SLOT_CENTERS` passa a ser por troféu. O teste "toda chave tem arte" já existe; acrescente um que proíbe dois arquivos idênticos (pega cópia provisória esquecida).
- [ ] **4.3 Comemorações:** revise os textos de `app/views/celebrations/*` para o mundo novo (semana com carimbo, chefe, fase, chegada a Consolação).
- [ ] Commit e push por lote.

**Roteiro de teste (etapa 4):**
1. Abra Troféus.
   Esperado: dois troféus, o do treino com 4 encaixes e o da viagem com 6; as insígnias não conquistadas em silhueta.
2. Abra o Mapa e o Diário.
   Esperado: cada cidade com o seu carimbo, todos diferentes entre si.
3. Abra a Fase.
   Esperado: o chefe da fase 1 com a arte nova (antes de 18/1, só o aviso de que ele aparece na semana 3).
4. Controle: o painel abre igual, só com a arte trocada.
   Esperado: nenhum quadro vazio nem imagem quebrada.

---

# Etapa 5: Strava de verdade (quando ele assinar, por volta de 10/1)

O código das tarefas 5.1 a 5.3 pode ser escrito antes da assinatura, com `FakeStravaClient`. A etapa só fecha com a Tarefa 5.4.

### Tarefa 5.1: só leitura e janela de 30 dias

**Files:** `app/models/strava/client.rb`, `strava/connection.rb`, `strava/importer.rb`, `app/models/concerns/backdatable.rb`, `app/models/walk.rb`, `test/support/fake_strava_client.rb`; apagar `strava/game_line.rb`, `app/jobs/strava/write_back_job.rb` e seus testes; `menus/_strava.html.erb` e `strava/connections_controller.rb` (sai o `update` do `write_back`).

**Interfaces (Produces):**
- `Strava::Client::SCOPE = "activity:read_all"`. Sai `update_description`.
- `Strava::Client#activities(access_token, after:) -> Array`: pede `per_page: 100`, `page: 1, 2, …` e junta até vir uma página com menos de 100. Qualquer erro numa página levanta o erro e não devolve nada.
- `Strava::Connection::SYNC_WINDOW_DAYS = 30`; `sync!` pede `after = (Date.current - 30).beginning_of_day`.
- `Walk`: caminhada com `strava_activity_id` aceita `walked_on` de até 30 dias; manual continua 7.
- O importador não chama mais `write_back` nem `achievement_keys`.

- [ ] Testes que falham: `activities` com 250 atividades simuladas faz 3 chamadas e devolve 250; erro na página 2 levanta `Strava::Error`; `sync!` importa uma caminhada de 20 dias atrás; caminhada manual de 20 dias atrás continua inválida; `authorize_url` não contém `activity:write`.
- [ ] Implemente, rode, commit e push: `feat: Strava só leitura, com busca de 30 dias paginada`.

### Tarefa 5.2: falha não conta como busca feita

- [ ] Teste que falha em `connection_test.rb`: `sync!` com cliente que levanta `Strava::Error` devolve `nil` e deixa `synced_at` como estava antes; uma segunda chamada logo em seguida tenta de novo (o cliente é chamado duas vezes).
- [ ] Implemente em `Strava::Connection#sync!`: guarde o `synced_at` anterior ao `claim_sync` e restaure-o no `rescue Strava::Error`. Duas buscas simultâneas continuam resultando em uma só.
- [ ] Commit e push: `fix: busca que falha no Strava libera a próxima tentativa`.

### Tarefa 5.3: peso da mochila escrito na atividade

**Files:** `app/models/strava/load_parser.rb` (novo), `strava/importer.rb`, `strava/connection.rb`
**Interfaces:** `Strava::LoadParser.kg(text) -> BigDecimal | nil`. `Strava::Importer.new(user, client:, access_token:)`.

- [ ] Testes do parser: `"Longa mochila 5kg"` → 5; `"mochila de 5,5 kg"` → 5.5; `"Mochila 6 KG"` → 6; `"5 km leve"` → nil; `"mochila 60kg"` → nil (acima de 40, que é o limite de `Walk#load_kg`); `nil` → nil.
- [ ] Testes do importador: peso no título preenche `load_kg` sem chamada extra; sem peso no título, o importador chama `client.activity(token, id)` uma vez por caminhada nova e lê a descrição; falha nessa chamada não impede a importação (fica sem peso).
- [ ] Implemente, commit e push: `feat: lê o peso da mochila do título ou da descrição no Strava`.

### Tarefa 5.4: primeira conexão real (com o Guilherme)

- [ ] Ele assina o Strava e cria o app em strava.com/settings/api (domínio de retorno: `localhost`). Você coloca `client_id`, `client_secret` e as chaves de criptografia nas credentials (`bin/rails credentials:edit`), sem mostrar os valores na conversa.
- [ ] Confirme na prática e ajuste o código se o Strava responder diferente: o status quando o refresh token foi revogado (hoje tratado como 400); o que vem quando a conta não tem assinatura; os cabeçalhos de limite (`X-RateLimit-Usage`).
- [ ] Anote o resultado em `docs/pendencias.md` (fecha a "Tarefa 8" antiga).

**Roteiro de teste (etapa 5):**
1. No painel, clique em "Conectar com Strava" e autorize.
   Esperado: volta ao Léguas com "Strava conectado"; a tela do Strava pede só permissão de leitura.
2. Olhe os dias da semana no painel.
   Esperado: as caminhadas gravadas no Strava desde 4/1 aparecem nos dias certos, e os desafios já feitos ficam marcados.
3. Grave uma caminhada curta no Strava com "mochila 3kg" no título, espere sincronizar e clique em "Buscar agora".
   Esperado: ela entra no dia de hoje, com 3 kg no Histórico.
4. Desligue a internet, clique em "Buscar agora", religue e clique de novo.
   Esperado: na primeira, um aviso de que não deu para falar com o Strava; na segunda, busca normal, sem esperar.
5. Controle: uma caminhada antiga, registrada à mão antes, continua no Histórico sem duplicar.
   Esperado: uma linha só para cada caminhada.

---

# Etapa 6: limpeza (depois da conexão real)

Só começa quando a etapa 5 passou no roteiro, porque a tela antiga de registrar é a reserva até lá.

### Tarefa 6.1: tirar o registro manual e a escada

- [ ] Rotas: `resources :walks, only: :index`; saem `routes`, `stair_sessions`, `walks/separation`. Apague controllers, views, helpers, Stimulus (`climb_preview`, `route_select`, `route_trace`, `steps`, `hello`) e testes correspondentes. As tabelas e os models `Route`, `StairSession`, `Mission` ficam (dados guardados), sem telas.
- [ ] `Walk`: sai `ensure_mission`. `User::Journey#xp`: saem missão e escada. `User::TrainingLog`: sai escada. `World::Challenge::KINDS` e `World::Boss::KINDS`: saem `stairs`, `climb`, `climb_with_load`, `distance_with_load`. `Strava::Importer`: sai a ligação com caminhada manual (`best_manual`, `link`, `import_separately`); caminhada manual antiga que coincidir com uma do Strava no mesmo dia e km parecido é só ignorada na importação, para não duplicar (mantenha `MATCH_TOLERANCE` para essa checagem).
- [ ] Perfil: saem os campos de meta diária e degraus. Fase e Menu: saem os botões de registrar e a missão do dia.
- [ ] Histórico: só leitura (sem editar nem excluir).
- [ ] `bin/rails test` verde; `grep -rn "stair\|mission\|route_" app/views app/frontend` não acha tela órfã.
- [ ] Commit e push: `refactor: sai o registro manual, a escada e a missão do dia`.

**Roteiro de teste (etapa 6):**
1. Abra o painel, a Fase e o Menu.
   Esperado: não há mais botão de registrar caminhada nem de escada, nem a missão do dia.
2. Abra o Histórico.
   Esperado: todas as caminhadas continuam lá, sem botões de editar ou excluir.
3. Abra o Perfil.
   Esperado: só nome e dados do viajante; sem meta diária nem degraus.
4. Controle: clique em "Buscar agora".
   Esperado: funciona como antes, e XP, nível e posição não mudaram com a limpeza.

---

# Etapa 7: a viagem (até abril)

- [ ] Spec curta própria, com `superpowers:brainstorming`, partindo da recomendação da spec: uma fase por dia, cada dia com seu chefe (`distance` com os km do dia; a Serra da Luminosa pode pedir um tipo novo por subida acumulada, `elevation`, lido de `elevation_gain_m`), comemoração de chegada a Aparecida e certificado. Depois, plano e construção pelo método.
- [ ] Pronta e testada com dados simulados até 15/4, antes do ensaio geral.

---

## Pendências a registrar ao começar (em `docs/pendencias.md`)

- Achados 2 e 3 da revisão de 12/12 (acesso recusado apaga a conexão sem aviso fora do "Buscar agora"; "Nada novo" com outra busca ainda rodando).
- Celular e app Android.
- Cobrar desnível nas semanas 13 a 15 pela subida que o Strava informa.
- Itens pequenos antigos do Strava que continuam valendo depois da etapa 5 (filtro do `code` no log, busca não cancelada ao sair da página). Os que falam de separar e de escrever no Strava deixam de existir: apague-os.
