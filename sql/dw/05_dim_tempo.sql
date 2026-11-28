-- =============================================================================
-- Geração da dimensão TEMPO: uma linha por dia, sem depender do OLTP.
-- Uso: CALL stg.gerar_dim_tempo(DATE '2024-01-01', DATE '2027-12-31');
-- Pode ser chamada de novo para estender o período (ON CONFLICT ignora dias já existentes).
-- =============================================================================
SET client_encoding = 'UTF8';   -- arquivos salvos em UTF-8 (evita acentos quebrados no Windows)
CREATE OR REPLACE PROCEDURE stg.gerar_dim_tempo(p_inicio DATE, p_fim DATE)
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO dw.dim_tempo (sk_tempo, data, dia, mes, nome_mes, trimestre, semestre,
                              ano, ano_mes, dia_semana, num_dia_semana, fim_de_semana)
    SELECT to_char(d, 'YYYYMMDD')::INT,
           d,
           EXTRACT(DAY FROM d),
           EXTRACT(MONTH FROM d),
           (ARRAY['Janeiro','Fevereiro','Março','Abril','Maio','Junho','Julho',
                  'Agosto','Setembro','Outubro','Novembro','Dezembro'])[EXTRACT(MONTH FROM d)],
           EXTRACT(QUARTER FROM d),
           CASE WHEN EXTRACT(MONTH FROM d) <= 6 THEN 1 ELSE 2 END,
           EXTRACT(YEAR FROM d),
           to_char(d, 'YYYY-MM'),
           (ARRAY['Domingo','Segunda-feira','Terça-feira','Quarta-feira',
                  'Quinta-feira','Sexta-feira','Sábado'])[EXTRACT(DOW FROM d) + 1],
           EXTRACT(DOW FROM d) + 1,
           EXTRACT(DOW FROM d) IN (0, 6)
    FROM generate_series(p_inicio, p_fim, INTERVAL '1 day') AS g(d)
    ON CONFLICT (sk_tempo) DO NOTHING;
END $$;