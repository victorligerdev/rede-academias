### Questão 11 – OLTP x OLAP no projeto

| Critério | OLTP (schema public) | OLAP (schemas dw e dwf) |
| --- | --- | --- |
| Objetivo | Registrar matrículas e pagamentos | Apoiar decisões de gestão |
| Usuário | Recepção e consultores (aplicação JPA) | Gerentes e analistas de BI |
| Operações | `INSERT`, `UPDATE` e `DELETE` de poucas linhas | `SELECT` com agregação de milhares de linhas |
| Modelo | Entidade-relacionamento normalizado (3FN) | Dimensional (estrela e floco de neve) |
| Dados | Estado atual | Histórico (SCD 2, dimensão Tempo) |
| Volatilidade | Muda a cada transação | Só cargas periódicas |
| Atualização | Em tempo real | Em lote, pelo ETL |
| Chaves | Geradas pela aplicação (`id`) | Substitutas (`sk_*`) |
| Volume por consulta | Uma ou poucas linhas | A base inteira (2.100 matrículas) |

### Questão 12 – As operações OLAP com o SQL executado

As definições estão na seção 3.5. Uma consulta de cada operação, executada no
modelo estrela (todas em `sql/olap/01_consultas_olap.sql`):

```sql
-- Roll-up: subtotais por trimestre e ano
SELECT t.ano, t.trimestre, t.mes, sum(f.valor_liquido)
FROM dw.fato_matricula f JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
GROUP BY ROLLUP (t.ano, t.trimestre, t.mes);

-- Drill-down: desce de categoria para pacote e periodicidade
SELECT p.pacote, p.periodicidade, count(*), sum(f.valor_liquido)
FROM dw.fato_matricula f JOIN dw.dim_plano p ON p.sk_plano = f.sk_plano
WHERE p.categoria = 'Premium' GROUP BY p.pacote, p.periodicidade;

-- Slice: fixa ano = 2025
SELECT u.nome, count(*), sum(f.valor_liquido)
FROM dw.fato_matricula f JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_unidade u ON u.sk_unidade = f.sk_unidade
WHERE t.ano = 2025 GROUP BY u.nome;

-- Dice: filtra UF, categoria e semestre
SELECT t.ano, u.uf, p.categoria, count(*)
FROM dw.fato_matricula f JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_unidade u ON u.sk_unidade = f.sk_unidade
JOIN dw.dim_plano p ON p.sk_plano = f.sk_plano
WHERE u.uf IN ('RN','PB') AND p.categoria IN ('Plus','Premium') AND t.semestre = 1
GROUP BY t.ano, u.uf, p.categoria;

-- Pivot: anos viram colunas
SELECT u.nome, sum(f.valor_liquido) FILTER (WHERE t.ano = 2025) AS "2025",
       sum(f.valor_liquido) FILTER (WHERE t.ano = 2026) AS "2026"
FROM dw.fato_matricula f JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
JOIN dw.dim_unidade u ON u.sk_unidade = f.sk_unidade GROUP BY u.nome;
```

### Questão 13 – Suporte, confiança e lift

Para uma regra A → B em N transações: suporte = n(A ∪ B) / N, a fração das
transações que têm os dois itens; confiança = suporte(A ∪ B) / suporte(A), a
chance de ter B dado que tem A; e lift = confiança / suporte(B), quantas vezes
ter A aumenta a chance de B em relação ao acaso (lift > 1 indica associação
positiva). Na regra Personal Trainer → Avaliação Física Mensal, o suporte de
5,19% indica que 109 das 2.100 matrículas têm os dois serviços; a confiança de
43,8%, que 109 das 249 matrículas com personal têm avaliação; e o lift de 8,43,
que ter personal multiplica por 8,4 a chance de ter avaliação.
