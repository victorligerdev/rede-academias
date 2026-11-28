-- =============================================================================
-- Área de STAGING: cópia temporária dos dados extraídos do OLTP, onde a
-- limpeza e a padronização acontecem antes da carga no DW.
-- As tabelas stg.* são esvaziadas a cada execução (TRUNCATE na extração).
-- =============================================================================
SET client_encoding = 'UTF8';   -- arquivos salvos em UTF-8 (evita acentos quebrados no Windows)
SET client_min_messages = warning;

DROP TABLE IF EXISTS stg.aluno, stg.unidade, stg.plano, stg.consultor,
    stg.servico, stg.matricula, stg.matricula_servico,
    stg.log_etl, stg.execucao_etl CASCADE;

-- Controle de execuções: guarda até qual matrícula já foi carregada (carga incremental)
CREATE TABLE stg.execucao_etl (
    id_execucao         SERIAL PRIMARY KEY,
    tipo                VARCHAR(12) NOT NULL,        -- INICIAL ou INCREMENTAL
    inicio              TIMESTAMP   NOT NULL DEFAULT clock_timestamp(),
    fim                 TIMESTAMP,
    ultimo_id_matricula BIGINT      NOT NULL DEFAULT 0
);
-- A execução inteira roda em uma única transação: se qualquer etapa falhar,
-- nada é gravado (nem no DW, nem aqui), e a próxima execução recomeça do mesmo ponto.

-- Log com a contagem de linhas antes e depois de cada etapa (prova da carga)
CREATE TABLE stg.log_etl (
    id_log        SERIAL PRIMARY KEY,
    id_execucao   INTEGER      NOT NULL REFERENCES stg.execucao_etl,
    etapa         VARCHAR(30)  NOT NULL,
    tabela        VARCHAR(40)  NOT NULL,
    linhas_antes  BIGINT       NOT NULL,
    linhas_depois BIGINT       NOT NULL,
    registrado_em TIMESTAMP    NOT NULL DEFAULT clock_timestamp()
);

CREATE TABLE stg.aluno (
    id_origem       BIGINT,
    nome            VARCHAR(120),
    sexo            VARCHAR(15),
    data_nascimento DATE,
    faixa_etaria    VARCHAR(20),
    bairro          VARCHAR(60),
    cidade          VARCHAR(80),
    uf              VARCHAR(2),
    data_cadastro   DATE
);

CREATE TABLE stg.unidade (
    id_origem         BIGINT,
    nome              VARCHAR(80),
    bairro            VARCHAR(60),
    cidade            VARCHAR(80),
    uf                VARCHAR(2),
    capacidade_alunos INTEGER,
    data_inauguracao  DATE
);

CREATE TABLE stg.plano (
    id_origem     BIGINT,
    codigo        VARCHAR(20),
    nome          VARCHAR(120),
    categoria     VARCHAR(40),

    pacote        VARCHAR(40),
    periodicidade VARCHAR(12),
    meses         SMALLINT,
    valor_mensal  NUMERIC(10,2),
    ativo         BOOLEAN
);

CREATE TABLE stg.consultor (
    id_origem       BIGINT,
    nome            VARCHAR(120),
    cargo           VARCHAR(20),
    unidade_lotacao VARCHAR(80)
);

CREATE TABLE stg.servico (
    id_origem    BIGINT,
    nome         VARCHAR(60),
    valor_mensal NUMERIC(10,2)
);

CREATE TABLE stg.matricula (
    id_matricula   BIGINT,
    aluno_id       BIGINT,
    plano_id       BIGINT,
    unidade_id     BIGINT,
    consultor_id   BIGINT,
    data_matricula DATE,
    status         VARCHAR(12),
    valor_bruto    NUMERIC(12,2),
    desconto       NUMERIC(12,2),
    valor_liquido  NUMERIC(12,2),

    meses          SMALLINT,
    qtd_servicos   SMALLINT,
    valor_plano    NUMERIC(12,2),
    valor_servicos NUMERIC(12,2)
);

CREATE TABLE stg.matricula_servico (
    id_matricula BIGINT,
    servico_id   BIGINT
);

-- Função auxiliar: conta as linhas de qualquer tabela
CREATE OR REPLACE FUNCTION stg.contar(p_tabela TEXT) RETURNS BIGINT
LANGUAGE plpgsql AS $$
DECLARE v BIGINT;
BEGIN
    EXECUTE format('SELECT count(*) FROM %s', p_tabela) INTO v;
    RETURN v;
END $$;

CREATE OR REPLACE FUNCTION stg.contagens(p_tabelas TEXT[]) RETURNS JSONB
LANGUAGE plpgsql AS $$
DECLARE t TEXT; r JSONB := '{}';
BEGIN
    FOREACH t IN ARRAY p_tabelas LOOP
        r := r || jsonb_build_object(t, stg.contar(t));
    END LOOP;
    RETURN r;
END $$;

CREATE OR REPLACE PROCEDURE stg.registrar_etapa(p_exec INT, p_etapa TEXT, p_antes JSONB)
LANGUAGE plpgsql AS $$
DECLARE t TEXT;
BEGIN
    FOR t IN SELECT jsonb_object_keys(p_antes) LOOP
        INSERT INTO stg.log_etl (id_execucao, etapa, tabela, linhas_antes, linhas_depois)
        VALUES (p_exec, p_etapa, t, (p_antes ->> t)::BIGINT, stg.contar(t));
    END LOOP;
END $$;