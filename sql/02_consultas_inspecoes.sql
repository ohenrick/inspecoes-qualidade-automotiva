-- PostgreSQL | Banco: inspecoes_qualidade
-- Execute após o script de povoamento. As consultas não alteram os dados.

-- 01. Duas reprovações mais recentes, com modelo, turno e limites do ponto.
SELECT
    i.id_inspecao,
    m.nome AS modelo,
    t.nome AS turno,
    ps.codigo AS ponto_solda,
    r.medicao_mm,
    ps.diametro_minimo_mm,
    ps.diametro_maximo_mm,
    r.data_hora_registro
FROM resultado_ponto AS r
JOIN inspecao AS i ON i.id_inspecao = r.id_inspecao
JOIN carroceria AS c ON c.id_carroceria = i.id_carroceria
JOIN modelo_veiculo AS m ON m.id_modelo = c.id_modelo
JOIN turno AS t ON t.id_turno = i.id_turno
JOIN rota_ponto AS rp ON rp.id_rota_ponto = r.id_rota_ponto
JOIN ponto_solda AS ps ON ps.id_ponto = rp.id_ponto
WHERE r.situacao = 'REPROVADO'
  AND i.status <> 'CANCELADA'
ORDER BY r.data_hora_registro DESC, r.id_resultado DESC
LIMIT 2;

-- 02. Até cinco não conformidades pendentes, priorizadas pelo prazo.
-- LEFT JOIN mantém as ocorrências que ainda não têm responsável.
SELECT
    n.id_nao_conformidade,
    n.id_resultado,
    tf.nome AS tipo_falha,
    tf.gravidade,
    n.status,
    n.prazo,
    COALESCE(p.nome, 'Não designado') AS responsavel
FROM nao_conformidade AS n
JOIN tipo_falha AS tf ON tf.id_tipo_falha = n.id_tipo_falha
LEFT JOIN profissional AS p ON p.id_profissional = n.id_responsavel
WHERE n.status IN ('ABERTA', 'EM_TRATAMENTO')
ORDER BY n.prazo ASC, n.id_nao_conformidade ASC
LIMIT 5;

-- 03. Até cinco modelos com maior taxa de reprovação.
-- O denominador é o total de medições registradas em inspeções não canceladas.
SELECT
    m.nome AS modelo,
    COUNT(*) AS total_medicoes,
    SUM(CASE WHEN r.situacao = 'REPROVADO' THEN 1 ELSE 0 END) AS reprovacoes,
    ROUND(
        100.0 * SUM(CASE WHEN r.situacao = 'REPROVADO' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS percentual_reprovacao
FROM resultado_ponto AS r
JOIN inspecao AS i ON i.id_inspecao = r.id_inspecao
JOIN carroceria AS c ON c.id_carroceria = i.id_carroceria
JOIN modelo_veiculo AS m ON m.id_modelo = c.id_modelo
WHERE i.status <> 'CANCELADA'
GROUP BY m.id_modelo, m.nome
ORDER BY percentual_reprovacao DESC, m.nome ASC, m.id_modelo ASC
LIMIT 5;
