-- =============================================================================
-- VALIDAÇÃO DA CARGA - rode depois de CALL stg.executar_etl();
--   psql -U postgres -d academia -f sql/dw/11_validacao.sql
-- Compare contagens e totais entre os modelos. Os indicadores de divergência devem retornar zero.
-- =============================================================================
SET client_encoding = 'UTF8';   -- arquivos salvos em UTF-8 (evita acentos quebrados no Windows)

\echo '== 1. Contagem de linhas antes/depois da última execução =='
SELECT l.etapa, l.tabela, l.linhas_antes, l.linhas_depois,
       l.linhas_depois - l.linhas_antes AS inseridas
FROM stg.log_etl l
WHERE l.id_execucao = (SELECT max(id_execucao) FROM stg.execucao_etl)
ORDER BY l.etapa, l.tabela;

\echo '== 2. Histórico de execuções =='
SELECT id_execucao, tipo, inicio, fim, ultimo_id_matricula FROM stg.execucao_etl ORDER BY 1;

\echo '== 3. OLTP x DW: quantidade e valores devem bater =='
SELECT 'matrículas' AS item,
       (SELECT count(*) FROM public.matricula)         AS oltp,
       (SELECT count(*) FROM dw.fato_matricula)        AS estrela,
       (SELECT count(*) FROM dwf.fato_matricula)       AS floco
UNION ALL
SELECT 'valor líquido total',
       (SELECT sum(valor_liquido) FROM public.matricula),
       (SELECT sum(valor_liquido) FROM dw.fato_matricula),
       (SELECT sum(valor_liquido) FROM dwf.fato_matricula)
UNION ALL
SELECT 'serviços contratados',
       (SELECT count(*) FROM public.matricula_servico),
       (SELECT count(*) FROM dw.ponte_matricula_servico),
       NULL
UNION ALL
SELECT 'alunos distintos',
       (SELECT count(*) FROM public.aluno),
       (SELECT count(DISTINCT id_origem) FROM dw.dim_aluno),
       (SELECT count(DISTINCT id_origem) FROM dwf.dim_aluno);

\echo '== 4. Status por matrícula: OLTP x DW (diferenças devem ser 0) =='
SELECT count(*) AS divergencias
FROM public.matricula m
JOIN dw.fato_matricula f ON f.id_matricula = m.id
WHERE f.status <> m.status OR f.valor_liquido <> m.valor_liquido;

\echo '== 5. Medidas derivadas consistentes =='
SELECT count(*) FILTER (WHERE valor_plano + valor_servicos <> valor_bruto) AS bruto_inconsistente,

       count(*) FILTER (WHERE valor_bruto - desconto <> valor_liquido)     AS liquido_inconsistente,

       count(*) FILTER (WHERE valor_plano <= 0)                            AS plano_sem_valor
FROM dw.fato_matricula;

\echo '== 6. SCD tipo 2: no máximo UMA versão atual por aluno =='
SELECT count(*) FILTER (WHERE atuais <> 1) AS alunos_com_erro_de_versao,
       count(*) FILTER (WHERE versoes > 1) AS alunos_com_historico
FROM (SELECT id_origem, count(*) AS versoes, count(*) FILTER (WHERE atual) AS atuais
      FROM dw.dim_aluno GROUP BY id_origem) x;

SELECT a.id_origem, a.sk_aluno, a.bairro, a.cidade, a.uf, a.data_inicio, a.data_fim, a.atual
FROM dw.dim_aluno a
WHERE a.id_origem IN (SELECT id_origem FROM dw.dim_aluno GROUP BY id_origem HAVING count(*) > 1)
ORDER BY a.id_origem, a.data_inicio
LIMIT 20;

\echo '== 7. Tratamento de nulos: membros "Não informado" =='
SELECT (SELECT count(*) FROM dw.fato_matricula WHERE sk_consultor = -1)          AS matriculas_sem_consultor,
       (SELECT count(*) FROM dw.dim_aluno WHERE faixa_etaria = 'Não informada')  AS alunos_sem_nascimento;

\echo '== 8. Período coberto (pelo menos 2 anos) =='
SELECT min(t.data) AS primeira_matricula, max(t.data) AS ultima_matricula,
       count(DISTINCT t.ano) AS anos_distintos
FROM dw.fato_matricula f JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo;