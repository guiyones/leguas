# Revisão guiada: achados da etapa "Buscar agora avisa a falha" (revisar-antes-do-pr etapa 2ef060a)
atualizado: 2026-12-12

1. [pendente] Falha carimba a hora da busca e o segundo clique volta a dizer "Nada novo" (comportamento, média)
2. [pendente] Acesso recusado apaga a conexão sem aviso fora do "Buscar agora" (comportamento, média, anterior)
3. [pendente] "Buscar agora" logo depois da busca automática diz "Nada novo" com a outra ainda rodando (comportamento, baixa)

Técnicos (corrigidos depois das decisões): motivo da falha explícito no resultado do sync! (média); log quando o acesso é recusado (baixa).
Descartados pelo verificador: result.blank? (gosto); tipo de resultado próprio da busca (sem ganho).
