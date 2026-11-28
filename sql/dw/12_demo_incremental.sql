-- Passo A, na aplicação JPA (menu 1, Cadastro de Alunos):
--   4 - Inserir: cadastre um aluno novo e anote o CPF.
--   5 - Atualizar: altere bairro, cidade ou UF de outro aluno já carregado no DW.
-- Passo B, no psql: este script insere a matrícula e executa o ETL incremental.
--   psql -U postgres -d academia -v cpf=CPF_DO_ALUNO_NOVO -f sql/dw/12_demo_incremental.sql
-- Repetir o roteiro com o mesmo CPF insere outra matrícula.
\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';

\if :{?cpf}
\else
    DO $$ BEGIN RAISE EXCEPTION 'Informe -v cpf=CPF_DO_ALUNO_NOVO ao chamar o psql.'; END $$;
\endif

BEGIN;
SELECT set_config('rede_academias.demo_cpf', :'cpf', true) AS demo_cpf \gset

DO $$
DECLARE
    cpf_novo text := current_setting('rede_academias.demo_cpf');
BEGIN
    IF btrim(cpf_novo) = '' THEN
        RAISE EXCEPTION 'O CPF do aluno novo deve ser preenchido.';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM public.aluno a JOIN public.pessoa p ON p.id = a.pessoa_id
        WHERE p.cpf = cpf_novo
    ) THEN
        RAISE EXCEPTION 'Aluno não encontrado para o CPF informado. Cadastre-o pela aplicação.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.plano WHERE codigo = 'BAS-MUS-MEN') THEN
        RAISE EXCEPTION 'Plano BAS-MUS-MEN não encontrado.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.unidade WHERE id = 1) THEN
        RAISE EXCEPTION 'Unidade 1 não encontrada.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM stg.execucao_etl WHERE tipo = 'INICIAL' AND fim IS NOT NULL) THEN
        RAISE EXCEPTION 'Execute a carga inicial do DW antes da demonstração.';
    END IF;
END $$;

\echo '== Antes do ETL =='
SELECT (SELECT count(*) FROM dw.fato_matricula) AS fato,
       (SELECT count(*) FROM dw.dim_aluno) AS dim_aluno;

INSERT INTO public.matricula (data_fim, data_inicio, data_matricula, desconto, status,
                              valor_bruto, valor_liquido, aluno_id, consultor_id, plano_id, unidade_id)
SELECT CURRENT_DATE + 29, CURRENT_DATE, CURRENT_DATE, 0, 'ATIVA',
       p.valor_mensal, p.valor_mensal, a.pessoa_id, NULL, p.id, 1
FROM public.aluno a
JOIN public.pessoa pe ON pe.id = a.pessoa_id
CROSS JOIN public.plano p
WHERE pe.cpf = :'cpf' AND p.codigo = 'BAS-MUS-MEN'
RETURNING id AS demo_matricula_id \gset

CALL stg.executar_etl();

\echo '== Depois do ETL incremental =='
SELECT (SELECT count(*) FROM dw.fato_matricula) AS fato,
       (SELECT count(*) FROM dw.dim_aluno) AS dim_aluno;

SELECT e.id_execucao, e.tipo, e.inicio, e.fim, e.ultimo_id_matricula
FROM stg.execucao_etl e
WHERE e.id_execucao = currval(pg_get_serial_sequence('stg.execucao_etl', 'id_execucao'));

SELECT etapa, tabela, linhas_antes, linhas_depois, linhas_depois - linhas_antes AS diferenca
FROM stg.log_etl
WHERE id_execucao = currval(pg_get_serial_sequence('stg.execucao_etl', 'id_execucao'))
ORDER BY etapa, tabela;

\echo '== O aluno novo e a matrícula criada no DW =='
SELECT f.id_matricula, a.sk_aluno, a.nome, a.cidade, a.uf,
       t.data, p.nome AS plano, f.valor_liquido, f.status
FROM dw.fato_matricula f
JOIN dw.dim_aluno a ON a.sk_aluno = f.sk_aluno
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_plano p ON p.sk_plano = f.sk_plano
WHERE f.id_matricula = :demo_matricula_id;

\echo '== Histórico de endereço dos alunos com mais de uma versão =='
SELECT id_origem, sk_aluno, nome, bairro, cidade, uf, data_inicio, data_fim, atual
FROM dw.dim_aluno
WHERE id_origem IN (SELECT id_origem FROM dw.dim_aluno GROUP BY id_origem HAVING count(*) > 1)
ORDER BY id_origem, data_inicio, sk_aluno;

COMMIT;
