-- Receita contratada por UF da unidade, categoria do plano e ano da matrícula.
-- Execute no psql após carregar o DW.
\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';

-- O mesmo snapshot e as mesmas consultas servem para conciliar, explicar e medir.
BEGIN ISOLATION LEVEL REPEATABLE READ;

CREATE TEMP VIEW receita_oltp AS
SELECT COALESCE(NULLIF(upper(btrim(u.uf)), ''), 'NI') AS uf,
       stg.padronizar(c.nome) AS categoria,
       EXTRACT(YEAR FROM m.data_matricula)::integer AS ano,
       sum(m.valor_liquido) AS receita
FROM public.matricula m
JOIN public.unidade u ON u.id = m.unidade_id
JOIN public.plano p ON p.id = m.plano_id
JOIN public.categoria_plano c ON c.id = p.categoria_id
GROUP BY 1, 2, 3;

CREATE TEMP VIEW receita_estrela AS
SELECT u.uf::text AS uf, p.categoria::text AS categoria, t.ano::integer AS ano,
       sum(f.valor_liquido) AS receita
FROM dw.fato_matricula f
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_unidade u ON u.sk_unidade = f.sk_unidade
JOIN dw.dim_plano p ON p.sk_plano = f.sk_plano
GROUP BY 1, 2, 3;

CREATE TEMP VIEW receita_floco AS
SELECT e.uf::text AS uf, cat.nome::text AS categoria, t.ano::integer AS ano,
       sum(f.valor_liquido) AS receita
FROM dwf.fato_matricula f
JOIN dwf.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dwf.dim_unidade u ON u.sk_unidade = f.sk_unidade
JOIN dwf.dim_cidade ci ON ci.sk_cidade = u.sk_cidade
JOIN dwf.dim_estado e ON e.sk_estado = ci.sk_estado
JOIN dwf.dim_plano p ON p.sk_plano = f.sk_plano
JOIN dwf.dim_categoria cat ON cat.sk_categoria = p.sk_categoria
GROUP BY 1, 2, 3;

\echo '== Conciliação da receita nos três modelos =='
DO $$
DECLARE
    divergencias bigint;
BEGIN
    SELECT count(*) INTO divergencias
    FROM pg_temp.receita_oltp o
    FULL JOIN pg_temp.receita_estrela e USING (uf, categoria, ano)
    FULL JOIN pg_temp.receita_floco f USING (uf, categoria, ano)
    WHERE o.receita IS DISTINCT FROM e.receita
       OR o.receita IS DISTINCT FROM f.receita;

    IF divergencias <> 0 THEN
        RAISE EXCEPTION 'Receita diverge em % grupo(s) de UF, categoria e ano.', divergencias;
    END IF;
    RAISE NOTICE 'Receitas equivalentes após a padronização de UF e categoria do ETL.';
END $$;

\echo '== Plano de execução: OLTP =='
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON) SELECT * FROM pg_temp.receita_oltp;
\echo '== Plano de execução: estrela =='
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON) SELECT * FROM pg_temp.receita_estrela;
\echo '== Plano de execução: floco de neve =='
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON) SELECT * FROM pg_temp.receita_floco;

\echo '== Tempo médio de 50 execuções por modelo =='
DO $$
DECLARE
    modelo text;
    consulta text;
    inicio timestamptz;
    total_ms numeric;
BEGIN
    FOREACH modelo IN ARRAY ARRAY['oltp', 'estrela', 'floco'] LOOP
        consulta := format('SELECT * FROM pg_temp.%I', 'receita_' || modelo);
        EXECUTE consulta;  -- aquecimento
        total_ms := 0;

        FOR i IN 1..50 LOOP
            inicio := clock_timestamp();
            EXECUTE consulta;
            total_ms := total_ms + EXTRACT(EPOCH FROM clock_timestamp() - inicio) * 1000;
        END LOOP;

        RAISE NOTICE '%: % ms (média de 50 execuções)', modelo, round(total_ms / 50, 3);
    END LOOP;
END $$;

-- Descarta as views temporárias criadas para a comparação.
ROLLBACK;
