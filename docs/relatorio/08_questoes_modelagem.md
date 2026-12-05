### Questão 8 – Granularidade da tabela fato

Granularidade (ou grão) é o nível de detalhe que uma linha da tabela fato
representa. Ela é a primeira decisão do projeto dimensional, porque define
quais dimensões e medidas cabem na fato: tudo o que estiver nela precisa ser
verdadeiro para aquele nível de detalhe (KIMBALL; ROSS, 2013). Quanto mais fino
o grão, mais perguntas o DW responde, e mais linhas ele guarda.

No trabalho, o grão é uma linha por matrícula: um plano vendido a um aluno, em
uma unidade, por um consultor, em uma data. Justificativa:

1. É o menor evento de venda que existe no OLTP. A matrícula já traz o cliente
   (aluno), o item (plano), o local (unidade) e a data, exatamente a estrutura
   pedida pelo enunciado (item 4.1).
2. As medidas de negócio nascem nesse nível: valor bruto, desconto e valor
   líquido são atributos da matrícula no OLTP.
3. Os serviços adicionais não mudam o grão: como uma matrícula tem de 0 a 5
   serviços, eles ficam na tabela ponte, e a fato guarda qtd_servicos e
   valor_servicos já somados.
4. As parcelas ficaram de fora de propósito. Elas têm outro grão (uma linha
   por parcela, cerca de [4.905] linhas) e outras datas (vencimento e
   pagamento). Misturá-las com a matrícula repetiria o valor da matrícula em
   cada parcela e faria somas erradas. O caminho certo seria uma segunda fato,
   `fato_pagamento`, compartilhando as dimensões.

Com isso a fato tem [2.100] linhas, uma por matrícula do OLTP, o que a
validação confirma comparando as contagens e a soma do valor líquido nos três
modelos (docs/evidencias/02_validacao_dw.txt).

### Questão 9 – Estrela x floco de neve no trabalho

A equipe montou os dois modelos sobre o mesmo assunto e o mesmo grão. No
floco, três dimensões foram normalizadas: Aluno → Cidade → Estado, Unidade →
Cidade → Estado e Plano → Categoria. Para comparar, a mesma pergunta foi
escrita nos dois: receita por UF da unidade, categoria do plano e ano.

No modelo estrela (3 junções):

```sql
SELECT u.uf, p.categoria, t.ano, sum(f.valor_liquido) AS receita
FROM dw.fato_matricula f
JOIN dw.dim_tempo   t ON t.sk_tempo   = f.sk_tempo
JOIN dw.dim_unidade u ON u.sk_unidade = f.sk_unidade
JOIN dw.dim_plano   p ON p.sk_plano   = f.sk_plano
GROUP BY u.uf, p.categoria, t.ano;
```

No floco de neve (6 junções), porque UF e categoria saíram das dimensões:

```sql
SELECT e.uf, cat.nome AS categoria, t.ano, sum(f.valor_liquido) AS receita
FROM dwf.fato_matricula f
JOIN dwf.dim_tempo     t   ON t.sk_tempo       = f.sk_tempo
JOIN dwf.dim_unidade   u   ON u.sk_unidade     = f.sk_unidade
JOIN dwf.dim_cidade    ci  ON ci.sk_cidade     = u.sk_cidade
JOIN dwf.dim_estado    e   ON e.sk_estado      = ci.sk_estado
JOIN dwf.dim_plano     p   ON p.sk_plano       = f.sk_plano
JOIN dwf.dim_categoria cat ON cat.sk_categoria = p.sk_categoria
GROUP BY e.uf, cat.nome, t.ano;
```

O script `sql/olap/02_comparacao_tempo.sql` executou cada versão 50 vezes,
depois de uma execução de aquecimento, junto com a mesma pergunta no OLTP:

| Modelo | Tabelas | Junções | Tempo médio (ms) |
| --- | --- | --- | --- |
| OLTP | matricula, unidade, plano, categoria_plano | 3 + EXTRACT(YEAR) na data | [preencher] |
| Estrela | fato, tempo, unidade, plano | 3 | [preencher] |
| Floco de neve | fato, tempo, unidade, cidade, estado, plano, categoria | 6 | [preencher] |

[Interpretem os números de vocês. Com cerca de 2.100 linhas, todas as tabelas
cabem na memória e as diferenças são de frações de milissegundo; o esperado
é o floco ser o mais lento pelas junções extras. Se o OLTP empatar ou ganhar,
expliquem: com poucos dados o custo das junções quase não aparece, e a
vantagem da estrela cresce com o volume, porque a fato é estreita e as
dimensões são pequenas.]

Conclusão da equipe: a estrela foi o modelo usado nas consultas OLAP porque dá
o mesmo resultado com metade das junções e consultas mais legíveis. O floco
faz sentido quando uma hierarquia é grande ou compartilhada; aqui ele
economiza apenas a repetição de 4 cidades e 3 estados.
