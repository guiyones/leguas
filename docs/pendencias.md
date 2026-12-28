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

## Ambiente
- Os 14 testes de sistema dão erro antes de começar (`Selenium::WebDriver::Error::InvalidArgumentError: * is not a valid URL`, Chrome 159). Já acontece no `main`. Origem: construção, 2026-12-12.
