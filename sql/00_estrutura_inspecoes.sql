-- PostgreSQL | Sistema de Gestão de Inspeções de Qualidade Automotiva
-- Conecte-se ao banco vazio inspecoes_qualidade antes de executar.
-- Este script só cria a estrutura; ele não apaga nem sobrescreve tabelas.
-- As PKs são INTEGER sem geração automática, pois a carga fornece os IDs.
BEGIN;
SET LOCAL search_path TO public;

-- Cadastros independentes.
CREATE TABLE profissional (
    id_profissional INTEGER PRIMARY KEY,
    matricula VARCHAR(30) NOT NULL UNIQUE,
    nome VARCHAR(120) NOT NULL,
    email VARCHAR(254) NOT NULL,
    perfil VARCHAR(30) NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('ATIVO', 'INATIVO'))
);

CREATE TABLE modelo_veiculo (
    id_modelo INTEGER PRIMARY KEY,
    nome VARCHAR(80) NOT NULL UNIQUE,
    ano_modelo INTEGER NOT NULL CHECK (ano_modelo > 0),
    descricao TEXT,
    status VARCHAR(20) NOT NULL CHECK (status IN ('ATIVO', 'INATIVO'))
);

CREATE TABLE turno (
    id_turno INTEGER PRIMARY KEY,
    nome VARCHAR(50) NOT NULL UNIQUE,
    hora_inicio TIME NOT NULL,
    hora_fim TIME NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('ATIVO', 'INATIVO')),
    -- Um turno pode atravessar a meia-noite.
    CONSTRAINT ck_turno_horarios CHECK (hora_inicio <> hora_fim)
);

CREATE TABLE equipamento_inspecao (
    id_equipamento INTEGER PRIMARY KEY,
    codigo VARCHAR(40) NOT NULL UNIQUE,
    numero_serie VARCHAR(80) NOT NULL,
    descricao TEXT,
    data_calibracao DATE NOT NULL,
    validade_calibracao DATE NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('ATIVO', 'INATIVO')),
    CONSTRAINT ck_equipamento_calibracao CHECK (validade_calibracao >= data_calibracao)
);

CREATE TABLE ponto_solda (
    id_ponto INTEGER PRIMARY KEY,
    codigo VARCHAR(40) NOT NULL UNIQUE,
    localizacao VARCHAR(180) NOT NULL,
    diametro_minimo_mm NUMERIC(7,3) NOT NULL,
    diametro_maximo_mm NUMERIC(7,3) NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('ATIVO', 'INATIVO')),
    CONSTRAINT ck_ponto_limites CHECK (
        diametro_minimo_mm >= 0 AND diametro_maximo_mm >= diametro_minimo_mm
    )
);

CREATE TABLE tipo_falha (
    id_tipo_falha INTEGER PRIMARY KEY,
    nome VARCHAR(120) NOT NULL UNIQUE,
    descricao TEXT,
    gravidade VARCHAR(20) NOT NULL CHECK (gravidade IN ('BAIXA', 'MEDIA', 'ALTA', 'CRITICA')),
    status VARCHAR(20) NOT NULL CHECK (status IN ('ATIVO', 'INATIVO'))
);

-- Estrutura das carrocerias e das rotas.
CREATE TABLE carroceria (
    id_carroceria INTEGER PRIMARY KEY,
    id_modelo INTEGER NOT NULL REFERENCES modelo_veiculo (id_modelo) ON DELETE RESTRICT,
    codigo_rastreio VARCHAR(60) NOT NULL UNIQUE,
    data_producao DATE NOT NULL
);

CREATE TABLE rota_inspecao (
    id_rota INTEGER PRIMARY KEY,
    id_modelo INTEGER NOT NULL REFERENCES modelo_veiculo (id_modelo) ON DELETE RESTRICT,
    nome VARCHAR(120) NOT NULL,
    versao VARCHAR(20) NOT NULL,
    descricao TEXT,
    status VARCHAR(20) NOT NULL CHECK (status IN ('ATIVA', 'INATIVA'))
);

CREATE TABLE rota_ponto (
    id_rota_ponto INTEGER PRIMARY KEY,
    id_rota INTEGER NOT NULL REFERENCES rota_inspecao (id_rota) ON DELETE RESTRICT,
    id_ponto INTEGER NOT NULL REFERENCES ponto_solda (id_ponto) ON DELETE RESTRICT,
    ordem_execucao INTEGER NOT NULL CHECK (ordem_execucao > 0),
    obrigatorio BOOLEAN NOT NULL,
    CONSTRAINT uq_rota_ponto UNIQUE (id_rota, id_ponto)
);

-- Execução das inspeções, resultados e tratamento das ocorrências.
CREATE TABLE inspecao (
    id_inspecao INTEGER PRIMARY KEY,
    id_carroceria INTEGER NOT NULL REFERENCES carroceria (id_carroceria) ON DELETE RESTRICT,
    id_rota INTEGER NOT NULL REFERENCES rota_inspecao (id_rota) ON DELETE RESTRICT,
    id_turno INTEGER NOT NULL REFERENCES turno (id_turno) ON DELETE RESTRICT,
    id_equipamento INTEGER NOT NULL REFERENCES equipamento_inspecao (id_equipamento) ON DELETE RESTRICT,
    id_auditor INTEGER NOT NULL REFERENCES profissional (id_profissional) ON DELETE RESTRICT,
    data_hora_inicio TIMESTAMPTZ NOT NULL,
    data_hora_fim TIMESTAMPTZ,
    status VARCHAR(20) NOT NULL CHECK (status IN ('ABERTA', 'CONCLUIDA', 'CANCELADA')),
    CONSTRAINT ck_inspecao_horarios CHECK (
        data_hora_fim IS NULL OR data_hora_fim >= data_hora_inicio
    ),
    CONSTRAINT ck_inspecao_fim_concluida CHECK (
        status <> 'CONCLUIDA' OR data_hora_fim IS NOT NULL
    )
);

CREATE TABLE resultado_ponto (
    id_resultado INTEGER PRIMARY KEY,
    id_inspecao INTEGER NOT NULL REFERENCES inspecao (id_inspecao) ON DELETE RESTRICT,
    id_rota_ponto INTEGER NOT NULL REFERENCES rota_ponto (id_rota_ponto) ON DELETE RESTRICT,
    medicao_mm NUMERIC(7,3) NOT NULL CHECK (medicao_mm >= 0),
    situacao VARCHAR(20) NOT NULL CHECK (situacao IN ('APROVADO', 'REPROVADO')),
    observacao TEXT,
    data_hora_registro TIMESTAMPTZ NOT NULL,
    CONSTRAINT uq_resultado_inspecao_ponto UNIQUE (id_inspecao, id_rota_ponto)
);

CREATE TABLE nao_conformidade (
    id_nao_conformidade INTEGER PRIMARY KEY,
    id_resultado INTEGER NOT NULL UNIQUE REFERENCES resultado_ponto (id_resultado) ON DELETE RESTRICT,
    id_tipo_falha INTEGER NOT NULL REFERENCES tipo_falha (id_tipo_falha) ON DELETE RESTRICT,
    -- O responsável pode ser designado depois da abertura.
    id_responsavel INTEGER REFERENCES profissional (id_profissional) ON DELETE RESTRICT,
    data_abertura DATE NOT NULL,
    prazo DATE NOT NULL,
    data_fechamento DATE,
    descricao TEXT NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('ABERTA', 'EM_TRATAMENTO', 'ENCERRADA')),
    CONSTRAINT ck_nao_conformidade_prazo CHECK (prazo >= data_abertura),
    CONSTRAINT ck_nao_conformidade_fechamento CHECK (
        data_fechamento IS NULL OR data_fechamento >= data_abertura
    )
);

CREATE TABLE acao_corretiva (
    id_acao INTEGER PRIMARY KEY,
    id_nao_conformidade INTEGER NOT NULL REFERENCES nao_conformidade (id_nao_conformidade) ON DELETE RESTRICT,
    id_responsavel INTEGER NOT NULL REFERENCES profissional (id_profissional) ON DELETE RESTRICT,
    data_prevista DATE NOT NULL,
    data_execucao DATE,
    descricao TEXT NOT NULL,
    resultado TEXT,
    status VARCHAR(20) NOT NULL CHECK (status IN ('PLANEJADA', 'EM_ANDAMENTO', 'CONCLUIDA', 'CANCELADA')),
    CONSTRAINT ck_acao_corretiva_execucao CHECK (
        status <> 'CONCLUIDA' OR data_execucao IS NOT NULL
    )
);

CREATE TABLE evidencia (
    id_evidencia INTEGER PRIMARY KEY,
    id_resultado INTEGER NOT NULL REFERENCES resultado_ponto (id_resultado) ON DELETE RESTRICT,
    id_profissional_upload INTEGER NOT NULL REFERENCES profissional (id_profissional) ON DELETE RESTRICT,
    nome_arquivo VARCHAR(255) NOT NULL,
    tipo_arquivo VARCHAR(100) NOT NULL,
    caminho_arquivo TEXT NOT NULL,
    descricao TEXT,
    data_upload TIMESTAMPTZ NOT NULL
);

-- Índices de apoio às junções. PKs e UNIQUE já têm índices próprios.
CREATE INDEX idx_inspecao_carroceria ON inspecao (id_carroceria);
CREATE INDEX idx_inspecao_rota ON inspecao (id_rota);
CREATE INDEX idx_rota_ponto_ponto ON rota_ponto (id_ponto);
CREATE INDEX idx_resultado_rota_ponto ON resultado_ponto (id_rota_ponto);
CREATE INDEX idx_nao_conformidade_tipo ON nao_conformidade (id_tipo_falha);
CREATE INDEX idx_acao_corretiva_ocorrencia ON acao_corretiva (id_nao_conformidade);
CREATE INDEX idx_evidencia_resultado ON evidencia (id_resultado);

-- Regras envolvendo várias tabelas. A conferência ocorre ao confirmar a
-- transação, permitindo cadastrar uma rota e seus pontos no mesmo bloco.
-- A varredura é deliberadamente simples para esta base didática.
CREATE FUNCTION validar_regras_inspecoes() RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO pg_catalog, public
AS $validar$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM inspecao AS i
        JOIN carroceria AS c USING (id_carroceria)
        JOIN rota_inspecao AS ri ON ri.id_rota = i.id_rota
        WHERE c.id_modelo <> ri.id_modelo
    ) THEN
        RAISE EXCEPTION USING ERRCODE = '23514',
            MESSAGE = 'A rota e a carroceria devem pertencer ao mesmo modelo.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM resultado_ponto AS r
        JOIN inspecao AS i USING (id_inspecao)
        JOIN rota_ponto AS rp USING (id_rota_ponto)
        WHERE rp.id_rota <> i.id_rota
    ) THEN
        RAISE EXCEPTION USING ERRCODE = '23514',
            MESSAGE = 'O ponto medido deve pertencer à rota da inspeção.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM nao_conformidade AS n
        JOIN resultado_ponto AS r USING (id_resultado)
        WHERE r.situacao <> 'REPROVADO'
    ) THEN
        RAISE EXCEPTION USING ERRCODE = '23514',
            MESSAGE = 'Somente um resultado reprovado pode gerar não conformidade.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM rota_inspecao AS ri
        WHERE NOT EXISTS (SELECT 1 FROM rota_ponto AS rp WHERE rp.id_rota = ri.id_rota)
    ) THEN
        RAISE EXCEPTION USING ERRCODE = '23514',
            MESSAGE = 'Cada rota deve conter pelo menos um ponto de solda.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM inspecao AS i
        WHERE i.status = 'CONCLUIDA'
          AND (
              NOT EXISTS (SELECT 1 FROM resultado_ponto AS r WHERE r.id_inspecao = i.id_inspecao)
              OR EXISTS (
                  SELECT 1
                  FROM rota_ponto AS rp
                  WHERE rp.id_rota = i.id_rota AND rp.obrigatorio
                    AND NOT EXISTS (
                        SELECT 1 FROM resultado_ponto AS r
                        WHERE r.id_inspecao = i.id_inspecao AND r.id_rota_ponto = rp.id_rota_ponto
                    )
              )
          )
    ) THEN
        RAISE EXCEPTION USING ERRCODE = '23514',
            MESSAGE = 'A inspeção concluída deve ter medições e cobrir os pontos obrigatórios.';
    END IF;

    RETURN NULL;
END;
$validar$;

-- Valida também alterações nas tabelas referenciadas, que podem afetar
-- vínculos já cadastrados sem modificar diretamente uma inspeção.
CREATE CONSTRAINT TRIGGER ct_inspecao_regras
AFTER INSERT OR UPDATE ON inspecao DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION validar_regras_inspecoes();

CREATE CONSTRAINT TRIGGER ct_carroceria_regras
AFTER UPDATE ON carroceria DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION validar_regras_inspecoes();

CREATE CONSTRAINT TRIGGER ct_rota_inspecao_regras
AFTER INSERT OR UPDATE ON rota_inspecao DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION validar_regras_inspecoes();

CREATE CONSTRAINT TRIGGER ct_rota_ponto_regras
AFTER INSERT OR UPDATE OR DELETE ON rota_ponto DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION validar_regras_inspecoes();

CREATE CONSTRAINT TRIGGER ct_resultado_ponto_regras
AFTER INSERT OR UPDATE OR DELETE ON resultado_ponto DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION validar_regras_inspecoes();

CREATE CONSTRAINT TRIGGER ct_nao_conformidade_regras
AFTER INSERT OR UPDATE ON nao_conformidade DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION validar_regras_inspecoes();

COMMIT;
