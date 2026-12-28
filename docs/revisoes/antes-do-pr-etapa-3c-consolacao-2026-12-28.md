# Revisão antes do PR: etapa 3c, largada em Consolação
base: 169b5ee
atualizado: 2026-12-28

Quatro revisores. Os achados foram conferidos no código por quem construiu, sem o agente verificador.

1. [pendente] (comportamento) O quadro dos dias parte a viagem em duas semanas — `app/helpers/dashboards_helper.rb:33`
2. [feito] A história de Borda da Mata ainda contava os km até Paraisópolis — `config/world/01_rumo_a_consolacao.yml:188`
3. [feito] Etapa 4 do plano falava em 9 insígnias e 5 encaixes na viagem
4. [feito] Validação da segunda usa `trip?` — `app/models/world/region.rb`
5. [feito] Testes: um por regra do calendário, nome que diz o que confere, teste de model fora do arquivo de telas, teste de frases antigas apagado
6. [não aplicado] Recusar longa marcada para depois do fim de uma semana encurtada: não acontece no conteúdo (a longa da semana 17 é na segunda), e seria regra para um caso que não existe
