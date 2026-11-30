-- PostgreSQL | Banco: inspecoes_qualidade
-- Execute somente em uma base de teste com a carga fictícia.
-- RETURNING mostra as linhas removidas. ROLLBACK desfaz os três testes.
BEGIN;

-- 01. Remover o registro do PDF simulado sem apagar a última
-- evidência do resultado 2. O DELETE não apaga arquivos do disco.
DELETE FROM evidencia AS e
WHERE e.id_evidencia = 2
  AND e.id_resultado = 2
  AND e.caminho_arquivo = 'simulado/ps002_leitura.pdf'
  AND EXISTS (
      SELECT 1
      FROM evidencia AS outra
      WHERE outra.id_resultado = e.id_resultado
        AND outra.id_evidencia <> e.id_evidencia
  )
RETURNING id_evidencia, id_resultado, nome_arquivo;

-- 02. Remover a inspeção de teste 5 somente se estiver cancelada
-- e não houver resultados vinculados a ela.
DELETE FROM inspecao AS i
WHERE i.id_inspecao = 5
  AND i.status = 'CANCELADA'
  AND NOT EXISTS (
      SELECT 1
      FROM resultado_ponto AS r
      WHERE r.id_inspecao = i.id_inspecao
  )
RETURNING id_inspecao, status;

-- 03. Remover o tipo de falha 3 somente se nenhuma
-- não conformidade fizer referência a esse cadastro.
DELETE FROM tipo_falha AS tf
WHERE tf.id_tipo_falha = 3
  AND tf.nome = 'Medição inválida'
  AND NOT EXISTS (
      SELECT 1
      FROM nao_conformidade AS n
      WHERE n.id_tipo_falha = tf.id_tipo_falha
  )
RETURNING id_tipo_falha, nome;

-- Executa agora as validações que normalmente ocorreriam no COMMIT.
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
