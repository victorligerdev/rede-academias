-- Consultas OLAP sobre o modelo estrela (schema dw): duas por operação.
-- Roll-up, drill-down, slice, dice e pivot, com GROUP BY ROLLUP e GROUP BY CUBE.
-- Execute no psql após carregar o DW: psql -U postgres -d academia -f sql/olap/01_consultas_olap.sql
\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';

-- =====================================================================
-- ROLL-UP: sobe na hierarquia e acrescenta subtotais.
-- =====================================================================

\echo '== Roll-up 1: receita líquida por ano > trimestre > mês =='
-- Linhas com trimestre ou mês nulos são os subtotais; a última é o total geral.
SELECT t.ano,
       t.trimestre,
       t.mes,
       count(*)                AS matriculas,
       sum(f.valor_liquido)    AS receita_liquida,
       CASE WHEN GROUPING(t.ano) = 1       THEN 'Total geral'
            WHEN GROUPING(t.trimestre) = 1 THEN 'Total do ano'
            WHEN GROUPING(t.mes) = 1       THEN 'Total do trimestre'
            ELSE 'Mês' END     AS nivel
FROM dw.fato_matricula f
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
GROUP BY ROLLUP (t.ano, t.trimestre, t.mes)
ORDER BY t.ano NULLS LAST, t.trimestre NULLS LAST, t.mes NULLS LAST;

\echo '== Roll-up 2: matrículas e receita por UF > cidade > unidade =='
-- O total geral é a maior linha do ROLLUP, então max(...) OVER () dá o denominador do percentual.
SELECT COALESCE(u.uf, 'Total')               AS uf,
       COALESCE(u.cidade, '(todas)')         AS cidade,
       COALESCE(u.nome, '(todas)')           AS unidade,
       count(*)                              AS matriculas,
       sum(f.valor_liquido)                  AS receita_liquida,
       round(100.0 * count(*) / max(count(*)) OVER (), 1)                         AS pct_matriculas,
       round(100.0 * sum(f.valor_liquido) / max(sum(f.valor_liquido)) OVER (), 1) AS pct_receita
FROM dw.fato_matricula f
JOIN dw.dim_unidade u ON u.sk_unidade = f.sk_unidade
GROUP BY ROLLUP (u.uf, u.cidade, u.nome)
ORDER BY u.uf NULLS LAST, u.cidade NULLS LAST, u.nome NULLS LAST;

-- =====================================================================
-- DRILL-DOWN: desce do nível agregado para o detalhe.
-- =====================================================================

\echo '== Drill-down 1a: receita por ano (nível de partida) =='
SELECT t.ano, count(*) AS matriculas, sum(f.valor_liquido) AS receita_liquida
FROM dw.fato_matricula f
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
GROUP BY t.ano
ORDER BY t.ano;

\echo '== Drill-down 1b: meses de 2025 =='
SELECT t.mes, t.nome_mes,
       count(*)             AS matriculas,
       sum(f.valor_liquido) AS receita_liquida,
       rank() OVER (ORDER BY sum(f.valor_liquido) DESC) AS posicao_receita
FROM dw.fato_matricula f
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
WHERE t.ano = 2025
GROUP BY t.mes, t.nome_mes
ORDER BY t.mes;

\echo '== Drill-down 2a: receita e ticket médio por categoria (nível de partida) =='
SELECT p.categoria,
       count(*)                                                   AS matriculas,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1)         AS pct_matriculas,
       sum(f.valor_liquido)                                       AS receita_liquida,
       round(100.0 * sum(f.valor_liquido) / sum(sum(f.valor_liquido)) OVER (), 1)
                                                                  AS pct_receita,
       round(avg(f.valor_liquido), 2)                             AS ticket_medio
FROM dw.fato_matricula f
JOIN dw.dim_plano p ON p.sk_plano = f.sk_plano
GROUP BY p.categoria
ORDER BY receita_liquida DESC;

\echo '== Drill-down 2b: categoria Premium aberta por pacote e periodicidade =='
SELECT p.pacote, p.periodicidade,
       count(*)                        AS matriculas,
       sum(f.valor_liquido)            AS receita_liquida,
       round(avg(f.valor_liquido), 2)  AS ticket_medio
FROM dw.fato_matricula f
JOIN dw.dim_plano p ON p.sk_plano = f.sk_plano
WHERE p.categoria = 'Premium'
GROUP BY p.pacote, p.periodicidade
ORDER BY p.pacote, min(p.meses);

-- =====================================================================
-- SLICE: fixa um valor em uma dimensão.
-- =====================================================================

\echo '== Slice 1: ano = 2025, por unidade =='
SELECT u.nome                          AS unidade,
       count(*)                        AS matriculas,
       sum(f.valor_liquido)            AS receita_liquida,
       round(avg(f.valor_liquido), 2)  AS ticket_medio
FROM dw.fato_matricula f
JOIN dw.dim_tempo t   ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_unidade u ON u.sk_unidade = f.sk_unidade
WHERE t.ano = 2025
GROUP BY u.nome
ORDER BY receita_liquida DESC;

\echo '== Slice 2: status = CANCELADA, por categoria =='
SELECT COALESCE(p.categoria, 'Total')                              AS categoria,
       count(*)                                                    AS cancelamentos,
       round(100.0 * count(*) / (SELECT count(*) FROM dw.fato_matricula), 1)
                                                                   AS pct_do_total,
       sum(f.valor_liquido)                                        AS receita_perdida
FROM dw.fato_matricula f
JOIN dw.dim_plano p ON p.sk_plano = f.sk_plano
WHERE f.status = 'CANCELADA'
GROUP BY ROLLUP (p.categoria)
ORDER BY p.categoria NULLS LAST;

-- =====================================================================
-- DICE: filtra várias dimensões ao mesmo tempo (subcubo).
-- =====================================================================

\echo '== Dice 1: UF em (RN, PB) x categoria em (Plus, Premium) x 1º semestre =='
SELECT t.ano, u.uf, p.categoria,
       count(*)             AS matriculas,
       sum(f.valor_liquido) AS receita_liquida
FROM dw.fato_matricula f
JOIN dw.dim_tempo t   ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_unidade u ON u.sk_unidade = f.sk_unidade
JOIN dw.dim_plano p   ON p.sk_plano = f.sk_plano
WHERE u.uf IN ('RN', 'PB')
  AND p.categoria IN ('Plus', 'Premium')
  AND t.semestre = 1
GROUP BY t.ano, u.uf, p.categoria
ORDER BY u.uf, p.categoria, t.ano;

\echo '== Dice 2: alunos de 18 a 34 anos x planos semestral/anual x a partir de 2025 =='
SELECT a.faixa_etaria, p.periodicidade, t.ano,
       count(*)             AS matriculas,
       sum(f.valor_liquido) AS receita_liquida
FROM dw.fato_matricula f
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_aluno a ON a.sk_aluno = f.sk_aluno
JOIN dw.dim_plano p ON p.sk_plano = f.sk_plano
WHERE a.faixa_etaria IN ('18 a 24', '25 a 34')
  AND p.periodicidade IN ('SEMESTRAL', 'ANUAL')
  AND t.ano >= 2025
GROUP BY a.faixa_etaria, p.periodicidade, t.ano
ORDER BY a.faixa_etaria, p.periodicidade, t.ano;

-- =====================================================================
-- PIVOT: gira uma dimensão de linhas para colunas.
-- =====================================================================

\echo '== Pivot 1: receita por unidade (linhas) x ano (colunas) =='
SELECT u.nome AS unidade,
       sum(f.valor_liquido) FILTER (WHERE t.ano = 2024) AS "2024",
       sum(f.valor_liquido) FILTER (WHERE t.ano = 2025) AS "2025",
       sum(f.valor_liquido) FILTER (WHERE t.ano = 2026) AS "2026",
       sum(f.valor_liquido)                             AS total,
       round(100 * (sum(f.valor_liquido) FILTER (WHERE t.ano = 2026)
                  / NULLIF(sum(f.valor_liquido) FILTER (WHERE t.ano = 2025), 0) - 1), 1)
                                                        AS crescimento_2026_pct
FROM dw.fato_matricula f
JOIN dw.dim_tempo t   ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_unidade u ON u.sk_unidade = f.sk_unidade
GROUP BY u.nome
ORDER BY total DESC;

\echo '== Pivot 2: matrículas por categoria (linhas) x periodicidade (colunas), com CUBE =='
-- O CUBE calcula todas as combinações e subtotais; o FILTER coloca as periodicidades em colunas.
-- A linha "Total" e a coluna "total" vêm dos subtotais do CUBE.
WITH cubo AS (
    SELECT p.categoria, p.periodicidade,
           GROUPING(p.categoria)     AS g_categoria,
           GROUPING(p.periodicidade) AS g_periodicidade,
           count(*)                  AS matriculas
    FROM dw.fato_matricula f
    JOIN dw.dim_plano p ON p.sk_plano = f.sk_plano
    GROUP BY CUBE (p.categoria, p.periodicidade)
)
SELECT CASE WHEN g_categoria = 1 THEN 'Total' ELSE categoria END       AS categoria,
       COALESCE(sum(matriculas) FILTER (WHERE periodicidade = 'MENSAL'), 0)     AS mensal,
       COALESCE(sum(matriculas) FILTER (WHERE periodicidade = 'TRIMESTRAL'), 0) AS trimestral,
       COALESCE(sum(matriculas) FILTER (WHERE periodicidade = 'SEMESTRAL'), 0)  AS semestral,
       COALESCE(sum(matriculas) FILTER (WHERE periodicidade = 'ANUAL'), 0)      AS anual,
       sum(matriculas) FILTER (WHERE g_periodicidade = 1)                       AS total
FROM cubo
GROUP BY g_categoria, categoria
ORDER BY g_categoria, categoria;
