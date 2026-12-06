## 3.4 ETL

ETL (*extract, transform, load*) é o processo que leva os dados do sistema transacional para o Data Warehouse em três movimentos: extrair os dados da fonte, transformá-los (limpar, padronizar e calcular) e carregá-los nas tabelas dimensionais e na fato (KIMBALL; ROSS, 2013). É na transformação que o DW se torna integrado, uma das características descritas por Inmon (2005): dados vindos de origens diferentes chegam com o mesmo formato e as mesmas regras. No trabalho, o ETL foi escrito em PL/pgSQL dentro do próprio PostgreSQL e roda com uma única chamada:

```sql
CALL stg.executar_etl();
```

A primeira chamada faz a carga inicial; as seguintes fazem a carga incremental. A procedure registra cada execução em `stg.execucao_etl` e roda tudo em uma única transação: se qualquer etapa falhar, nada é gravado, e a execução seguinte recomeça do mesmo ponto. O Quadro 1 mostra as etapas.

**Quadro 1 – Etapas do ETL no trabalho**

| Etapa (log) | Procedure | O que faz |
| --- | --- | --- |
| 1-extracao | `stg.extrair` | Copia os cadastros do OLTP para a staging; das matrículas, só as novas e as que mudaram de status |
| 2-dimensoes | `stg.transformar` e `stg.carregar_dimensoes` | Limpa e padroniza na staging; carrega as dimensões com SCD tipo 1 e tipo 2 |
| 3-fato | `stg.carregar_fato` | Troca as chaves do OLTP pelas substitutas, insere as matrículas novas e a tabela ponte |
| 4-floco | `stg.carregar_floco` | Copia a estrela para o floco de neve, com as mesmas chaves |

Fonte: autoria própria (`sql/dw/`).

### Staging

A área de staging (schema `stg`) tem uma tabela para cada cadastro do OLTP (aluno, unidade, plano, consultor, serviço, matrícula e matrícula-serviço), esvaziadas a cada execução. Ela isola o OLTP do trabalho de limpeza: a extração é uma leitura simples, e os erros são corrigidos na cópia, sem tocar na aplicação nem no DW.

### Transformação

A função `stg.padronizar` remove espaços extras, troca textos vazios por "Não informado" e aplica `initcap` apenas quando o valor veio todo em maiúsculas ou todo em minúsculas, o que preserva nomes já corretos como "Planalto 13 de Maio". A UF vai para maiúsculas e, se faltar, vira "NI"; o desconto nulo vira 0. A procedure também calcula valores que não existem no OLTP: a faixa etária do aluno, o número de meses e o pacote do plano, o valor dos serviços (soma mensal vezes os meses) e o valor do plano (bruto menos serviços). Na fato, esses valores permitem as medidas derivadas `valor_mensal_liquido` e `percentual_desconto`. A matrícula sem consultor entra com a chave −1, o membro "Não informado" da dimensão.

### Dimensões e chaves substitutas

Toda dimensão tem uma chave substituta (`sk_*`, tipo `SERIAL`), e a chave do OLTP fica guardada em `id_origem`. A dimensão Tempo não vem do OLTP: `stg.gerar_dim_tempo` a gera com `generate_series`, uma linha por dia, e a instalação cria 1.461 dias (de 01/01/2024 a 31/12/2027). Plano, unidade, consultor e serviço são SCD tipo 1: o dado novo entra e o que mudou é sobrescrito (`INSERT ... ON CONFLICT DO UPDATE`). O aluno é SCD tipo 2 em bairro, cidade e UF: a versão atual de quem mudou de endereço é encerrada (`data_fim`, `atual = false`) e uma nova linha é criada com outra chave substituta. Como o OLTP não registra a data da mudança, a nova versão vale a partir do dia da execução do ETL.

### Carga incremental da fato

A extração traz os cadastros inteiros, para que as mudanças nas dimensões sejam detectadas, mas as matrículas entram só quando o `id` é maior que o último já carregado ou quando o status mudou em relação à fato. Em `stg.carregar_fato`, as matrículas já carregadas com status ou valor diferente são atualizadas; as novas são inseridas, ligadas à versão do aluno vigente na data da matrícula (ou à atual, se não houver). Rodar o ETL de novo sem mudanças no OLTP não altera nenhuma tabela.

### Prova da carga

A tabela `stg.log_etl` guarda, para cada etapa e tabela, as linhas antes e depois da execução. O script `sql/dw/11_validacao.sql` confere os resultados em oito verificações. Na carga inicial, as contagens foram as do Quadro 2, e os totais bateram entre OLTP, estrela e floco, sem divergência de status ou valor (`docs/evidencias/02_validacao_dw.txt`).

**Quadro 2 – Linhas carregadas na carga inicial**

| Tabela | Linhas |
| --- | --- |
| `dw.dim_aluno` | [767] |
| `dw.dim_plano` | 100 |
| `dw.dim_unidade` | 5 |
| `dw.dim_consultor` | [36] (35 consultores e o membro −1) |
| `dw.dim_tempo` | 1.461 |
| `dw.fato_matricula` | [2.100] |
| `dw.ponte_matricula_servico` | [1.142] |
| `dwf.fato_matricula` | [2.100] |

Fonte: `stg.log_etl` e `docs/evidencias/02_validacao_dw.txt`.