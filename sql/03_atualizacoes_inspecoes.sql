-- PostgreSQL | Banco: inspecoes_qualidade
-- Execute após a carga fictícia. RETURNING mostra a linha alterada.
-- ROLLBACK ao final desfaz o teste e preserva os dados iniciais.
BEGIN;

-- 01. Designar a gestora à não conformidade 2 e iniciar o tratamento.
-- A FK recebe o ID de uma profissional existente, ativa e com perfil de gestora.
UPDATE nao_conformidade AS n
SET id_responsavel = p.id_profissional,
    status = 'EM_TRATAMENTO'
FROM profissional AS p
WHERE n.id_nao_conformidade = 2
  AND n.status = 'ABERTA'
  AND n.id_responsavel IS NULL
  AND p.matricula = 'MAT-003'
  AND p.perfil = 'GESTOR'
  AND p.status = 'ATIVO'
RETURNING n.id_nao_conformidade, n.id_responsavel, n.status;

-- 02. Encerrar a inspeção 2 somente se houver medições e todos os
-- pontos obrigatórios da rota tiverem resultado.
-- O horário de fim não pode anteceder o início nem a última medição.
UPDATE inspecao AS i
SET status = 'CONCLUIDA',
    data_hora_fim = TIMESTAMPTZ '2026-11-24 19:10:00-03:00'
WHERE i.id_inspecao = 2
  AND i.status = 'ABERTA'
  AND i.data_hora_fim IS NULL
  AND i.data_hora_inicio <= TIMESTAMPTZ '2026-11-24 19:10:00-03:00'
  AND (
      SELECT MAX(r.data_hora_registro)
      FROM resultado_ponto AS r
      WHERE r.id_inspecao = i.id_inspecao
  ) <= TIMESTAMPTZ '2026-11-24 19:10:00-03:00'
  AND NOT EXISTS (
      SELECT 1
      FROM rota_ponto AS rp
      WHERE rp.id_rota = i.id_rota
        AND rp.obrigatorio = TRUE
        AND NOT EXISTS (
            SELECT 1
            FROM resultado_ponto AS r
            WHERE r.id_inspecao = i.id_inspecao
              AND r.id_rota_ponto = rp.id_rota_ponto
        )
  )
RETURNING i.id_inspecao, i.status, i.data_hora_fim;

-- 03. Antecipar a ação corretiva 3, ainda não executada,
-- de 02/12 para 01/12, sem ultrapassar o prazo da não conformidade.
UPDATE acao_corretiva AS a
SET data_prevista = DATE '2026-12-01'
FROM nao_conformidade AS n
WHERE a.id_acao = 3
  AND a.id_nao_conformidade = n.id_nao_conformidade
  AND a.status = 'PLANEJADA'
  AND a.data_execucao IS NULL
  AND a.data_prevista = DATE '2026-12-02'
  AND n.status IN ('ABERTA', 'EM_TRATAMENTO')
  AND DATE '2026-12-01' BETWEEN n.data_abertura AND n.prazo
RETURNING a.id_acao, a.id_nao_conformidade, a.data_prevista;

-- Executa agora as validações que normalmente ocorreriam no COMMIT.
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
