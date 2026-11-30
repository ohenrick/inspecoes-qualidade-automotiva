-- PostgreSQL | Banco: inspecoes_qualidade
-- Carga fictícia inicial: executar uma vez, após criar as 14 tabelas.
-- As chaves primárias INT recebem valores explícitos para facilitar os testes.
-- A transação evita que uma falha deixe apenas parte da carga gravada.
BEGIN;

-- 01. Profissionais: dois auditores e uma gestora da qualidade.
INSERT INTO profissional (id_profissional, matricula, nome, email, perfil, status)
VALUES
    (1, 'MAT-001', 'Ana Ribeiro', 'ana.ribeiro@example.com', 'AUDITOR', 'ATIVO'),
    (2, 'MAT-002', 'Bruno Costa', 'bruno.costa@example.com', 'AUDITOR', 'ATIVO'),
    (3, 'MAT-003', 'Carla Mendes', 'carla.mendes@example.com', 'GESTOR', 'ATIVO');

-- 02. Modelos: servirão de referência para carrocerias e rotas.
INSERT INTO modelo_veiculo (id_modelo, nome, ano_modelo, descricao, status)
VALUES
    (1, 'Spin', 2026, 'Modelo usado no cenário de teste.', 'ATIVO'),
    (2, 'Tracker', 2026, 'Modelo usado no cenário de teste.', 'ATIVO'),
    (3, 'Montana', 2026, 'Modelo usado no cenário de teste.', 'ATIVO');

-- 03. Turnos: o noturno termina no dia seguinte.
INSERT INTO turno (id_turno, nome, hora_inicio, hora_fim, status)
VALUES
    (1, 'Diurno', '06:00:00', '18:00:00', 'ATIVO'),
    (2, 'Noturno', '18:00:00', '06:00:00', 'ATIVO');

-- 04. Equipamentos: calibração válida nas datas das inspeções.
INSERT INTO equipamento_inspecao
    (id_equipamento, codigo, numero_serie, descricao,
     data_calibracao, validade_calibracao, status)
VALUES
    (1, 'US-001', 'SIM-US-001', 'Medidor por ultrassom 01', '2026-10-01', '2027-04-01', 'ATIVO'),
    (2, 'US-002', 'SIM-US-002', 'Medidor por ultrassom 02', '2026-10-15', '2027-04-15', 'ATIVO');

-- 05. Pontos de solda: limites de aceitação simulados, em milímetros.
INSERT INTO ponto_solda
    (id_ponto, codigo, localizacao, diametro_minimo_mm, diametro_maximo_mm, status)
VALUES
    (1, 'PS-001', 'Lateral dianteira esquerda', 5.000, 7.000, 'ATIVO'),
    (2, 'PS-002', 'Lateral dianteira direita',  5.000, 7.000, 'ATIVO'),
    (3, 'PS-003', 'Coluna central esquerda',   4.800, 6.800, 'ATIVO'),
    (4, 'PS-004', 'Coluna central direita',    5.000, 7.200, 'ATIVO'),
    (5, 'PS-005', 'Travessa traseira esquerda', 5.200, 7.400, 'ATIVO'),
    (6, 'PS-006', 'Travessa traseira direita',  5.000, 7.400, 'ATIVO');

-- 06. Tipos de falha: o terceiro fica sem vínculo para um teste futuro.
INSERT INTO tipo_falha (id_tipo_falha, nome, descricao, gravidade, status)
VALUES
    (1, 'Diâmetro abaixo do mínimo', 'Medição inferior ao limite do ponto.', 'ALTA', 'ATIVO'),
    (2, 'Diâmetro acima do máximo', 'Medição superior ao limite do ponto.', 'MEDIA', 'ATIVO'),
    (3, 'Medição inválida', 'Não foi possível obter uma leitura válida.', 'MEDIA', 'ATIVO');

-- 07. Carrocerias: cada uma pertence a um modelo já cadastrado.
INSERT INTO carroceria (id_carroceria, id_modelo, codigo_rastreio, data_producao)
VALUES
    (1, 1, 'CAR-SP-001', '2026-11-23'),
    (2, 1, 'CAR-SP-002', '2026-11-24'),
    (3, 2, 'CAR-TR-001', '2026-11-24'),
    (4, 3, 'CAR-MO-001', '2026-11-25');

-- 08. Rotas: uma rota de inspeção para cada modelo.
INSERT INTO rota_inspecao (id_rota, id_modelo, nome, versao, descricao, status)
VALUES
    (1, 1, 'Rota Spin',    '1.0', 'Verificação das laterais dianteiras.', 'ATIVA'),
    (2, 2, 'Rota Tracker', '1.0', 'Verificação das colunas centrais.', 'ATIVA'),
    (3, 3, 'Rota Montana', '1.0', 'Verificação das travessas traseiras.', 'ATIVA');

-- 09. Vínculos rota-ponto: dois pontos por rota na ordem indicada.
-- A combinação (id_rota, id_ponto) não se repete.
INSERT INTO rota_ponto (id_rota_ponto, id_rota, id_ponto, ordem_execucao, obrigatorio)
VALUES
    (1, 1, 1, 1, TRUE),
    (2, 1, 2, 2, TRUE),
    (3, 2, 3, 1, TRUE),
    (4, 2, 4, 2, TRUE),
    (5, 3, 5, 1, TRUE),
    (6, 3, 6, 2, TRUE);

-- 10. Inspeções: cada carroceria usa uma rota do mesmo modelo.
-- Quatro ficam abertas para praticar UPDATE; a quinta foi cancelada sem medições.
INSERT INTO inspecao
    (id_inspecao, id_carroceria, id_rota, id_turno, id_equipamento,
     id_auditor, data_hora_inicio, data_hora_fim, status)
VALUES
    (1, 1, 1, 1, 1, 1, '2026-11-24 08:10:00-03:00', NULL, 'ABERTA'),
    (2, 2, 1, 2, 2, 2, '2026-11-24 19:00:00-03:00', NULL, 'ABERTA'),
    (3, 3, 2, 1, 1, 1, '2026-11-25 09:00:00-03:00', NULL, 'ABERTA'),
    (4, 4, 3, 2, 2, 2, '2026-11-25 19:30:00-03:00', NULL, 'ABERTA'),
    (5, 4, 3, 1, 1, 1, '2026-11-26 10:00:00-03:00',
        '2026-11-26 10:08:00-03:00', 'CANCELADA');

-- 11. Resultados: um registro por ponto da rota em cada inspeção.
-- As situações refletem os limites fictícios: 5 aprovados e 3 reprovados.
INSERT INTO resultado_ponto
    (id_resultado, id_inspecao, id_rota_ponto, medicao_mm,
     situacao, observacao, data_hora_registro)
VALUES
    (1, 1, 1, 5.800, 'APROVADO',  NULL,                       '2026-11-24 08:12:00-03:00'),
    (2, 1, 2, 4.600, 'REPROVADO', 'Abaixo do limite mínimo.',  '2026-11-24 08:15:00-03:00'),
    (3, 2, 1, 6.100, 'APROVADO',  NULL,                       '2026-11-24 19:03:00-03:00'),
    (4, 2, 2, 5.400, 'APROVADO',  NULL,                       '2026-11-24 19:06:00-03:00'),
    (5, 3, 3, 4.500, 'REPROVADO', 'Abaixo do limite mínimo.',  '2026-11-25 09:03:00-03:00'),
    (6, 3, 4, 5.800, 'APROVADO',  NULL,                       '2026-11-25 09:06:00-03:00'),
    (7, 4, 5, 6.300, 'APROVADO',  NULL,                       '2026-11-25 19:33:00-03:00'),
    (8, 4, 6, 7.700, 'REPROVADO', 'Acima do limite máximo.',   '2026-11-25 19:36:00-03:00');

-- 12. Não conformidades: somente resultados reprovados geram ocorrências.
-- A ocorrência 2 ilustra a FK opcional: ainda não há responsável designado.
INSERT INTO nao_conformidade
    (id_nao_conformidade, id_resultado, id_tipo_falha, id_responsavel,
     data_abertura, prazo, data_fechamento, descricao, status)
VALUES
    (1, 2, 1, 3,    '2026-11-24', '2026-11-30', NULL, 'Diâmetro insuficiente no ponto PS-002.', 'EM_TRATAMENTO'),
    (2, 5, 1, NULL, '2026-11-25', '2026-12-02', NULL, 'Diâmetro insuficiente no ponto PS-003.', 'ABERTA'),
    (3, 8, 2, 3,    '2026-11-25', '2026-12-03', NULL, 'Diâmetro superior ao máximo no ponto PS-006.', 'ABERTA');

-- 13. Ações corretivas: uma ocorrência pode ter mais de uma ação.
INSERT INTO acao_corretiva
    (id_acao, id_nao_conformidade, id_responsavel, data_prevista, data_execucao,
     descricao, resultado, status)
VALUES
    (1, 1, 3, '2026-11-26', '2026-11-26', 'Conferir parâmetros da estação.', 'Parâmetros registrados.', 'CONCLUIDA'),
    (2, 1, 3, '2026-11-30', NULL, 'Programar nova medição após a revisão.', NULL, 'PLANEJADA'),
    (3, 3, 3, '2026-12-02', NULL, 'Investigar a leitura acima do limite.', NULL, 'PLANEJADA');

-- 14. Evidências: um registro por arquivo. Os caminhos são fictícios.
INSERT INTO evidencia
    (id_evidencia, id_resultado, id_profissional_upload, nome_arquivo,
     tipo_arquivo, caminho_arquivo, descricao, data_upload)
VALUES
    (1, 2, 1, 'ps002_foto.jpg', 'image/jpeg',
        'simulado/ps002_foto.jpg', 'Foto da área inspecionada.', '2026-11-24 08:18:00-03:00'),
    (2, 2, 1, 'ps002_leitura.pdf', 'application/pdf',
        'simulado/ps002_leitura.pdf', 'Registro da leitura.', '2026-11-24 08:20:00-03:00'),
    (3, 5, 1, 'ps003_foto.jpg', 'image/jpeg',
        'simulado/ps003_foto.jpg', 'Foto do ponto reprovado.', '2026-11-25 09:09:00-03:00'),
    (4, 8, 2, 'ps006_foto.jpg', 'image/jpeg',
        'simulado/ps006_foto.jpg', 'Foto do ponto reprovado.', '2026-11-25 19:40:00-03:00');

COMMIT;
