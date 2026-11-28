-- Etapa 2: os schemas do DW ficam no mesmo banco do OLTP da Etapa 1.
-- Rodar com: psql -U postgres -d academia -f sql/dw/01_esquemas.sql
SET client_encoding = 'UTF8';
CREATE SCHEMA IF NOT EXISTS stg;
CREATE SCHEMA IF NOT EXISTS dw;
CREATE SCHEMA IF NOT EXISTS dwf;

COMMENT ON SCHEMA stg IS 'Área de staging e procedures do ETL';
COMMENT ON SCHEMA dw  IS 'Data Warehouse - modelo estrela (fato matrícula)';
COMMENT ON SCHEMA dwf IS 'Data Warehouse - modelo floco de neve (fato matrícula)';
