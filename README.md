# Rumo

A training companion for a pilgrimage on foot. You log your walks, or let Strava bring them in, and see how the training is going: what this week asks for, which town comes next, and which stamps you have already earned.

It is built for one walk in particular: the Caminho da Fé, 127 km from Consolação to Aparecida, Brazil, from May 2 to 7, 2027, after 17 weeks of training. The interface is in Brazilian Portuguese and made for the computer screen.

## What it does

- **Semana (week):** the week's long walk, shorter walks and pack weight, plus the next town and how far it is. If your longest walk of the past 30 days is too short to build on, the suggested long walk is held back.
- **Caminho (route):** the elevation profile of the whole route, from the first training week to Aparecida, with the story of each town. For the trip, it also says where to sleep and where to find support along the way.
- **Credencial (pilgrim's passport):** a stamp for each of the 16 towns, an insignia for each of the four training rehearsals, and a certificate on arrival.
- **Caminhadas (walks):** every walk grouped by week, with time, climb, pack weight and route trace. You can save the routes you repeat, and stair sessions are logged too.
- **Celebrations:** a single screen gathers everything a walk has earned.
- **Strava import:** the app only reads your activities and never writes to them. A walk you had already logged by hand is linked instead of duplicated.
- **Passwordless login:** email → 6-digit code → session. No passwords stored.

## How it's built

- **Rails 8.1** on Ruby 4.0, **SQLite**, **Hotwire** (Turbo + Stimulus) and **Tailwind CSS 4**
- **Solid Queue, Solid Cache and Solid Cable**, so there's no Redis to run
- **Kamal** + Thruster for deployment
- The pilgrimage (weeks, towns, distances, elevation) lives in YAML and JSON under `config/world/`, and the art is SVG in `app/assets/images/art/`. None of it goes into the database.
- Progress is never stored. Position, stamps and completed weeks are always worked out from the user's walks (`User::Journey`), so there's no state that can drift out of sync. Only the celebrations already seen are saved.
- Built test-first with **Minitest**, including system tests. Logic tests run against a small fake pilgrimage in `test/world/`.
- **CI on GitHub Actions:** Brakeman, bundler-audit, importmap audit, RuboCop, unit and system tests.

## Running locally

```bash
bin/setup        # installs gems, prepares the database, starts the server
bin/dev          # starts Rails + Tailwind watcher
```

Tests:

```bash
bin/rails test
bin/rails test:system
```

## Status

In active development, ahead of the walk in May 2027. Design documents are in `docs/superpowers/specs/`, in Portuguese.

The repository is still called `leguas`, the app's first name.
