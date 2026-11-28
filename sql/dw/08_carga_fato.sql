-- =============================================================================
-- CARGA DA FATO (incremental)
--   * matrículas novas: troca as chaves do OLTP pelas chaves substitutas;
--   * matrículas que mudaram de status: atualiza a linha já existente;
--   * serviços contratados: tabela ponte.
-- Busca da versão do aluno (SCD 2): a versão vigente na data da matrícula;
-- se não houver (matrícula registrada antes do cadastro), usa a versão atual.
-- =============================================================================
SET client_encoding = 'UTF8';   -- arquivos salvos em UTF-8 (evita acentos quebrados no Windows)
CREATE OR REPLACE PROCEDURE stg.carregar_fato()
LANGUAGE plpgsql AS $$
DECLARE v_min DATE; v_max DATE;
BEGIN
    -- garante que a dimensão Tempo cobre todas as datas que vão entrar
    SELECT min(data_matricula), max(data_matricula) INTO v_min, v_max FROM stg.matricula;
    IF v_min IS NOT NULL THEN
        CALL stg.gerar_dim_tempo(v_min, v_max);
    END IF;

    -- 1) matrículas já carregadas cujo status (e valores) mudou no OLTP
    UPDATE dw.fato_matricula f
       SET status = m.status,
           desconto = m.desconto,
           valor_liquido = m.valor_liquido,
           valor_mensal_liquido = round(m.valor_liquido / m.meses, 2),
           percentual_desconto = round(100 * m.desconto / NULLIF(m.valor_bruto, 0), 2)
      FROM stg.matricula m
     WHERE f.id_matricula = m.id_matricula
       AND (f.status, f.valor_liquido) IS DISTINCT FROM (m.status, m.valor_liquido);

    -- 2) matrículas novas
    INSERT INTO dw.fato_matricula (id_matricula, sk_tempo, sk_aluno, sk_plano, sk_unidade,
        sk_consultor, status, quantidade, meses, qtd_servicos, valor_plano, valor_servicos,
        valor_bruto, desconto, valor_liquido, valor_mensal_liquido, percentual_desconto)
    SELECT m.id_matricula,
           to_char(m.data_matricula, 'YYYYMMDD')::INT,
           a.sk_aluno,
           p.sk_plano,
           u.sk_unidade,
           COALESCE(c.sk_consultor, -1),              -- sem consultor -> membro "Não informado"
           m.status,
           1,
           m.meses,
           m.qtd_servicos,
           m.valor_plano,
           m.valor_servicos,
           m.valor_bruto,
           m.desconto,
           m.valor_liquido,
           round(m.valor_liquido / m.meses, 2),
           COALESCE(round(100 * m.desconto / NULLIF(m.valor_bruto, 0), 2), 0)
    FROM stg.matricula m
    JOIN dw.dim_plano   p ON p.id_origem = m.plano_id
    JOIN dw.dim_unidade u ON u.id_origem = m.unidade_id
    LEFT JOIN dw.dim_consultor c ON c.id_origem = m.consultor_id
    CROSS JOIN LATERAL (
        SELECT d.sk_aluno
        FROM dw.dim_aluno d
        WHERE d.id_origem = m.aluno_id
        ORDER BY (m.data_matricula BETWEEN d.data_inicio AND d.data_fim) DESC, d.atual DESC
        LIMIT 1
    ) a
    WHERE NOT EXISTS (SELECT 1 FROM dw.fato_matricula f WHERE f.id_matricula = m.id_matricula);

    -- 3) serviços adicionais das matrículas carregadas
    INSERT INTO dw.ponte_matricula_servico (id_matricula, sk_servico)
    SELECT ms.id_matricula, s.sk_servico
    FROM stg.matricula_servico ms
    JOIN dw.dim_servico s ON s.id_origem = ms.servico_id

    ON CONFLICT DO NOTHING;
END $$;