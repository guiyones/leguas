# Revisão guiada: achados da revisão completa do PR #26 (main..82998cb)
Lista de achados, sem hash. Os técnicos já foram corrigidos.
atualizado: 2026-12-29

1. [pendente] No Caminho, clicar numa cidade cancela a busca ou a troca de tela em andamento
2. [pendente] Sem conexão, "Buscar no Strava" não faz nada
3. [pendente] "Não é esta caminhada" deixa na manual o tempo e a subida do Strava
4. [pendente] Com duas atividades no dia, liga a primeira parecida, e não a mais parecida
5. [pendente] Sete pequenos: acesso recusado em "Separar"; "viajante" em três textos; "você está aqui" depois da chegada; Caminhadas velha ao voltar; aviso repetido ao voltar; "Falta 0 km"; erro 404 depois de entrar

Técnicos corrigidos: erros do Strava no log; recusa de token antigo não apaga a conexão renovada; limite de tempo do Strava; teste da falha de rede; teste de Rotas com data fixa; testes que não provavam o nome ou usavam o mundo real; permissão do Strava num lugar só; data do ensaio conferida uma vez; 25 carimbos do Vento Austral em standby.
Adiados, em `docs/pendencias.md`, na seção da revisão completa.
Descartados: `next_milestone`, valor padrão de `entries_newest_first`, renomear "boss", `.topbar__strava`, perfis repetidos, svg da seta, símbolo do ensaio, números por extenso, erro da busca no console; hora da busca em dois formatos e cor do "Voltar à Credencial" (os dois estão certos como estão).
