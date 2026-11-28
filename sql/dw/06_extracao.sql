-- Extração completa dos cadastros para detectar mudanças nas dimensões.
-- Matrículas entram pelo ID incremental ou por mudança de status.
SET client_encoding = 'UTF8';

CREATE OR REPLACE PROCEDURE stg.extrair(p_ultimo_id BIGINT)
LANGUAGE plpgsql AS $$
BEGIN
    TRUNCATE stg.aluno, stg.unidade, stg.plano, stg.consultor, stg.servico,
             stg.matricula, stg.matricula_servico;

    -- Herança JOINED: os dados comuns ficam em pessoa.
    INSERT INTO stg.aluno (id_origem, nome, sexo, data_nascimento, bairro, cidade, uf, data_cadastro)
    SELECT a.pessoa_id, p.nome, p.sexo, p.data_nascimento, p.bairro, p.cidade, p.uf, a.data_cadastro
    FROM public.aluno a
    JOIN public.pessoa p ON p.id = a.pessoa_id;

    INSERT INTO stg.unidade (id_origem, nome, bairro, cidade, uf, capacidade_alunos, data_inauguracao)
    SELECT id, nome, bairro, cidade, uf, capacidade_alunos, data_inauguracao
    FROM public.unidade;

    INSERT INTO stg.plano (id_origem, codigo, nome, categoria, periodicidade, valor_mensal, ativo)
    SELECT p.id, p.codigo, p.nome, c.nome, p.periodicidade, p.valor_mensal, p.ativo
    FROM public.plano p
    JOIN public.categoria_plano c ON c.id = p.categoria_id;

    INSERT INTO stg.consultor (id_origem, nome, cargo, unidade_lotacao)
    SELECT f.pessoa_id, p.nome, f.cargo, u.nome
    FROM public.funcionario f
    JOIN public.pessoa p ON p.id = f.pessoa_id
    LEFT JOIN public.unidade u ON u.id = f.unidade_id;

    INSERT INTO stg.servico (id_origem, nome, valor_mensal)
    SELECT id, nome, valor_mensal
    FROM public.servico_adicional;

    INSERT INTO stg.matricula (id_matricula, aluno_id, plano_id, unidade_id, consultor_id,
                               data_matricula, status, valor_bruto, desconto, valor_liquido)
    SELECT m.id, m.aluno_id, m.plano_id, m.unidade_id, m.consultor_id,
           m.data_matricula, m.status, m.valor_bruto, m.desconto, m.valor_liquido
    FROM public.matricula m
    WHERE m.id > p_ultimo_id
       OR EXISTS (
           SELECT 1 FROM dw.fato_matricula f
           WHERE f.id_matricula = m.id AND f.status <> m.status
       );

    INSERT INTO stg.matricula_servico (id_matricula, servico_id)
    SELECT ms.matricula_id, ms.servico_id
    FROM public.matricula_servico ms
    JOIN stg.matricula sm ON sm.id_matricula = ms.matricula_id;
END $$;
