-- PostgreSQL | Execute após 00 e 01, usando a carga fictícia original.
-- Cada caso verifica o código de erro e, quando necessário, a mensagem.
BEGIN;
SET LOCAL search_path TO public;
SET CONSTRAINTS ALL IMMEDIATE;

DO $testes$
DECLARE
    caso RECORD;
    codigo TEXT;
    mensagem TEXT;
    total INTEGER := 0;
BEGIN
    FOR caso IN
        SELECT *
        FROM (VALUES
            ('FK inexistente',
             $sql$INSERT INTO carroceria
                 (id_carroceria, id_modelo, codigo_rastreio, data_producao)
                 VALUES (90, 999, 'CAR-TESTE', DATE '2026-11-24')$sql$,
             ARRAY['23503'], NULL),
            ('Medição duplicada',
             $sql$INSERT INTO resultado_ponto
                 (id_resultado, id_inspecao, id_rota_ponto,
                  medicao_mm, situacao, data_hora_registro)
                 VALUES (90, 1, 1, 6.000, 'APROVADO', '2026-11-24 08:20:00-03:00')$sql$,
             ARRAY['23505'], NULL),
            ('Ponto fora da rota',
             $sql$INSERT INTO resultado_ponto
                 (id_resultado, id_inspecao, id_rota_ponto,
                  medicao_mm, situacao, data_hora_registro)
                 VALUES (90, 1, 3, 6.000, 'APROVADO', '2026-11-24 08:20:00-03:00')$sql$,
             ARRAY['23514'], 'ponto medido'),
            ('Carroceria de modelo diferente da rota',
             $sql$UPDATE carroceria SET id_modelo = 2 WHERE id_carroceria = 1$sql$,
             ARRAY['23514'], 'mesmo modelo'),
            ('Não conformidade de resultado aprovado',
             $sql$INSERT INTO nao_conformidade
                 (id_nao_conformidade, id_resultado, id_tipo_falha,
                  data_abertura, prazo, descricao, status)
                 VALUES (90, 1, 1, '2026-11-24', '2026-11-28', 'Teste', 'ABERTA')$sql$,
             ARRAY['23514'], 'resultado reprovado'),
            ('Rota sem pontos',
             $sql$INSERT INTO rota_inspecao (id_rota, id_modelo, nome, versao, status)
                 VALUES (90, 1, 'Rota de teste', '1.0', 'ATIVA')$sql$,
             ARRAY['23514'], 'conter pelo menos um ponto'),
            ('Inspeção concluída sem medições',
             $sql$UPDATE inspecao SET status = 'CONCLUIDA' WHERE id_inspecao = 5$sql$,
             ARRAY['23514'], 'pontos obrigatórios'),
            ('Exclusão de cadastro referenciado',
             $sql$DELETE FROM tipo_falha WHERE id_tipo_falha = 1$sql$,
             ARRAY['23503', '23001'], NULL)
        ) AS dados(nome, comando, codigos, trecho)
    LOOP
        -- O bloco EXCEPTION desfaz o comando que gerou a violação.
        BEGIN
            EXECUTE caso.comando;
            RAISE EXCEPTION 'Falhou: % foi aceito indevidamente.', caso.nome;
        EXCEPTION
            WHEN integrity_constraint_violation THEN
                GET STACKED DIAGNOSTICS codigo = RETURNED_SQLSTATE, mensagem = MESSAGE_TEXT;
                IF NOT (codigo = ANY (caso.codigos))
                    OR (caso.trecho IS NOT NULL AND strpos(mensagem, caso.trecho) = 0)
                THEN
                    RAISE EXCEPTION 'Falhou: % retornou %: %', caso.nome, codigo, mensagem;
                END IF;
                total := total + 1;
                RAISE NOTICE 'OK: % (SQLSTATE %)', caso.nome, codigo;
        END;
    END LOOP;
    RAISE NOTICE '% testes de integridade aprovados.', total;
END;
$testes$;

ROLLBACK;
