-- =============================================================================
-- TRANSFORMAÇÃO (na staging) e CARGA DAS DIMENSÕES
--   limpeza ......... TRIM e espaços repetidos removidos
--   padronização .... nomes em "Título" quando vierem todo em maiúsculas/minúsculas,
--                     UF em maiúsculas, sexo e enums legíveis, pacote a partir do código
--   nulos ........... textos ausentes viram 'Não informado'; data de nascimento
--                     ausente vira faixa etária 'Não informada'; desconto nulo vira 0
--   derivados ....... faixa etária, meses do plano, valor dos serviços e do plano
--   SCD tipo 1 ...... plano, unidade, consultor, serviço (sobrescreve)
--   SCD tipo 2 ...... aluno: mudança de bairro, cidade ou UF cria nova versão
-- =============================================================================
SET client_encoding = 'UTF8';   -- arquivos salvos em UTF-8 (evita acentos quebrados no Windows)

-- Padroniza um texto: tira espaços extras e só aplica INITCAP quando o valor
-- veio todo em maiúsculas ou todo em minúsculas (preserva "Planalto 13 de Maio").
CREATE OR REPLACE FUNCTION stg.padronizar(p TEXT, p_padrao TEXT DEFAULT 'Não informado')
RETURNS TEXT LANGUAGE sql IMMUTABLE AS $$

    SELECT CASE
             WHEN p IS NULL OR btrim(p) = '' THEN p_padrao
             WHEN btrim(p) = upper(btrim(p)) OR btrim(p) = lower(btrim(p))
                  THEN initcap(regexp_replace(btrim(p), '\s+', ' ', 'g'))
             ELSE regexp_replace(btrim(p), '\s+', ' ', 'g')
           END
$$;

CREATE OR REPLACE PROCEDURE stg.transformar()
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE stg.aluno SET
        nome   = stg.padronizar(nome),
        sexo   = stg.padronizar(sexo),
        bairro = stg.padronizar(bairro),
        cidade = stg.padronizar(cidade),
        uf     = COALESCE(NULLIF(upper(btrim(uf)), ''), 'NI'),
        faixa_etaria = CASE
            WHEN data_nascimento IS NULL THEN 'Não informada'
            WHEN date_part('year', age(CURRENT_DATE, data_nascimento)) < 18 THEN 'Até 17'
            WHEN date_part('year', age(CURRENT_DATE, data_nascimento)) < 25 THEN '18 a 24'
            WHEN date_part('year', age(CURRENT_DATE, data_nascimento)) < 35 THEN '25 a 34'
            WHEN date_part('year', age(CURRENT_DATE, data_nascimento)) < 45 THEN '35 a 44'
            WHEN date_part('year', age(CURRENT_DATE, data_nascimento)) < 60 THEN '45 a 59'
            ELSE '60 ou mais' END;

    UPDATE stg.unidade SET
        nome   = stg.padronizar(nome),
        bairro = stg.padronizar(bairro),
        cidade = stg.padronizar(cidade),
        uf     = COALESCE(NULLIF(upper(btrim(uf)), ''), 'NI');

    UPDATE stg.plano SET
        nome          = stg.padronizar(nome),
        categoria     = stg.padronizar(categoria),
        periodicidade = upper(btrim(periodicidade)),
        meses = CASE upper(btrim(periodicidade))
                    WHEN 'MENSAL' THEN 1 WHEN 'TRIMESTRAL' THEN 3
                    WHEN 'SEMESTRAL' THEN 6 WHEN 'ANUAL' THEN 12 ELSE 1 END,
        pacote = CASE split_part(codigo, '-', 2)
                    WHEN 'MUS' THEN 'Musculação'
                    WHEN 'MFU' THEN 'Musculação + Funcional'
                    WHEN 'AQU' THEN 'Aquático'
                    WHEN 'LUT' THEN 'Lutas'
                    WHEN 'TOT' THEN 'Total'
                    ELSE 'Outro' END;

    UPDATE stg.consultor SET
        nome            = stg.padronizar(nome),
        cargo           = COALESCE(cargo, 'Não informado'),
        unidade_lotacao = stg.padronizar(unidade_lotacao);

    UPDATE stg.servico SET nome = stg.padronizar(nome);

    -- Medidas derivadas da matrícula
    UPDATE stg.matricula m SET
        desconto       = COALESCE(m.desconto, 0),
        meses          = p.meses,
        qtd_servicos   = 0,
        valor_servicos = 0
    FROM stg.plano p
    WHERE p.id_origem = m.plano_id;

    UPDATE stg.matricula m SET
        qtd_servicos   = s.qtd,
        valor_servicos = s.mensal * m.meses
    FROM (SELECT ms.id_matricula, count(*) AS qtd, sum(sv.valor_mensal) AS mensal
          FROM stg.matricula_servico ms
          JOIN stg.servico sv ON sv.id_origem = ms.servico_id
          GROUP BY ms.id_matricula) s
    WHERE s.id_matricula = m.id_matricula;

    -- o valor bruto do OLTP = plano x meses + serviços x meses
    UPDATE stg.matricula SET valor_plano = valor_bruto - valor_servicos;
END $$;

CREATE OR REPLACE PROCEDURE stg.carregar_dimensoes()
LANGUAGE plpgsql AS $$
BEGIN
    -- ---------- SCD tipo 1: insere o que é novo e sobrescreve o que mudou ----------
    INSERT INTO dw.dim_plano (id_origem, codigo, nome, categoria, pacote, periodicidade,
                              meses, valor_mensal, ativo)
    SELECT id_origem, codigo, nome, categoria, pacote, periodicidade, meses, valor_mensal, ativo
    FROM stg.plano
    ON CONFLICT (id_origem) DO UPDATE SET
        codigo = EXCLUDED.codigo, nome = EXCLUDED.nome, categoria = EXCLUDED.categoria,
        pacote = EXCLUDED.pacote, periodicidade = EXCLUDED.periodicidade,
        meses = EXCLUDED.meses, valor_mensal = EXCLUDED.valor_mensal, ativo = EXCLUDED.ativo;

    INSERT INTO dw.dim_unidade (id_origem, nome, bairro, cidade, uf, capacidade_alunos, data_inauguracao)

    SELECT id_origem, nome, bairro, cidade, uf, capacidade_alunos, data_inauguracao
    FROM stg.unidade
    ON CONFLICT (id_origem) DO UPDATE SET
        nome = EXCLUDED.nome, bairro = EXCLUDED.bairro, cidade = EXCLUDED.cidade,
        uf = EXCLUDED.uf, capacidade_alunos = EXCLUDED.capacidade_alunos,
        data_inauguracao = EXCLUDED.data_inauguracao;

    INSERT INTO dw.dim_consultor (id_origem, nome, cargo, unidade_lotacao)
    SELECT id_origem, nome, cargo, unidade_lotacao FROM stg.consultor
    ON CONFLICT (id_origem) DO UPDATE SET
        nome = EXCLUDED.nome, cargo = EXCLUDED.cargo, unidade_lotacao = EXCLUDED.unidade_lotacao;

    INSERT INTO dw.dim_servico (id_origem, nome, valor_mensal)
    SELECT id_origem, nome, valor_mensal FROM stg.servico
    ON CONFLICT (id_origem) DO UPDATE SET
        nome = EXCLUDED.nome, valor_mensal = EXCLUDED.valor_mensal;

    -- ---------- SCD tipo 2 no aluno (bairro, cidade, UF) ----------
    -- 1) encerra a versão atual de quem mudou de endereço
    UPDATE dw.dim_aluno d
       SET data_fim = CURRENT_DATE - 1,
           atual    = FALSE
      FROM stg.aluno s
     WHERE d.id_origem = s.id_origem
       AND d.atual
       AND (d.bairro, d.cidade, d.uf) IS DISTINCT FROM (s.bairro, s.cidade, s.uf);

    -- 2) cria a versão atual para alunos novos e para os que acabaram de mudar.
    --    Aluno novo: a versão vale desde o cadastro. Aluno que mudou: vale a partir de hoje.
    INSERT INTO dw.dim_aluno (id_origem, nome, sexo, faixa_etaria, bairro, cidade, uf,
                              data_cadastro, data_inicio, data_fim, atual)
    SELECT s.id_origem, s.nome, s.sexo, s.faixa_etaria, s.bairro, s.cidade, s.uf, s.data_cadastro,

           CASE WHEN EXISTS (SELECT 1 FROM dw.dim_aluno h WHERE h.id_origem = s.id_origem)
                THEN CURRENT_DATE ELSE s.data_cadastro END,
           DATE '9999-12-31', TRUE
    FROM stg.aluno s
    WHERE NOT EXISTS (SELECT 1 FROM dw.dim_aluno d WHERE d.id_origem = s.id_origem AND d.atual);

    -- 3) atributos que NÃO guardam histórico (tipo 1) são corrigidos na versão atual
    UPDATE dw.dim_aluno d
       SET nome = s.nome, sexo = s.sexo, faixa_etaria = s.faixa_etaria,
           data_cadastro = s.data_cadastro
      FROM stg.aluno s
     WHERE d.id_origem = s.id_origem
       AND d.atual
       AND (d.nome, d.sexo, d.faixa_etaria, d.data_cadastro)
           IS DISTINCT FROM (s.nome, s.sexo, s.faixa_etaria, s.data_cadastro);
END $$;