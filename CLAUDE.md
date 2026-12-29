# Rumo

App de peregrinação que acompanha o treino para o Caminho da Fé (viagem de 2 a 7/5/2027, saindo de Consolação); a pasta e o repositório seguem `leguas`. Specs vigentes: `docs/superpowers/specs/2026-12-28-rumo-design.md` e `docs/superpowers/specs/2026-12-28-caminho-da-fe-design.md`. Estilo: `STYLE.md`.

- Só PC. Nada de celular nem app Android por enquanto.
- O jogo conta de 4/1/2027 em diante. Caminhadas anteriores ficam no histórico, sem contar para a posição.

- Rails 8 + SQLite + Hotwire + Tailwind 4. JS em `app/frontend/`.
- Conteúdo do mundo em `config/world/<peregrinação>/`, uma pasta por peregrinação, arte em SVG em `app/assets/images/art/`. Nada disso vai pro banco.
- Progresso é sempre calculado da soma das caminhadas (`User::Journey`). Nunca grave posição.
- TDD sempre: `bin/rails test`, `bin/rails test:system`.
- Testes de lógica usam o mundo pequeno de `test/world/` (fora de `test/fixtures`, porque `fixtures :all` carrega subpastas).
