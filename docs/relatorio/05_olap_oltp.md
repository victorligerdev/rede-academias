## 3.5 OLAP x OLTP

O OLTP (*online transaction processing*) registra as operações do dia a dia:
muitas transações curtas, de poucas linhas, feitas por usuários operacionais
sobre um modelo normalizado. O OLAP (*online analytical processing*) responde
perguntas de gestão: poucas consultas, que agregam milhares de linhas de
histórico, sobre um modelo dimensional (HAN; KAMBER; PEI, 2011). O quadro
comparativo com oito critérios está na questão 11.

Há três formas de armazenar o cubo OLAP. No ROLAP os dados ficam em tabelas
relacionais e o cubo é montado por SQL; no MOLAP ficam em uma estrutura
multidimensional própria, com agregados pré-calculados; o HOLAP combina os dois,
com detalhes no relacional e agregados no multidimensional. O trabalho usa
ROLAP: o cubo é a estrela no PostgreSQL, consultada com `GROUP BY ROLLUP` e
`GROUP BY CUBE`.

As operações OLAP são: **roll-up**, que sobe na hierarquia e agrega (de mês para
trimestre e ano); **drill-down**, o inverso, que desce ao detalhe; **slice**,
que fixa um valor de uma dimensão e corta uma fatia do cubo; **dice**, que
filtra várias dimensões ao mesmo tempo e forma um subcubo; e **pivot**, que gira
os eixos, levando uma dimensão das linhas para as colunas. Foram executadas duas
consultas por operação no modelo estrela (`sql/olap/01_consultas_olap.sql`):

| Operação | Consulta | Resultado principal |
| --- | --- | --- |
| Roll-up 1 | Receita por ano > trimestre > mês | 2024: R$ 28,9 mil; 2025: R$ 435,4 mil; 2026: R$ 744,2 mil (+71%) |
| Roll-up 2 | Matrículas por UF > cidade > unidade | RN tem 64% das matrículas e 61% da receita |
| Drill-down 1 | Ano → meses de 2025 | Dezembro é o mês mais fraco; julho tem a maior receita |
| Drill-down 2 | Categoria → pacotes do Premium | Premium: 14% das matrículas, 26% da receita, ticket de R$ 1.029 |
| Slice 1 | Ano = 2025, por unidade | João Pessoa supera Tirol em receita com 79 matrículas a menos |
| Slice 2 | Status = CANCELADA | 114 cancelamentos (5,4%); o Premium perde R$ 18,6 mil |
| Dice 1 | RN/PB × Plus/Premium × 1º semestre | Premium em PB: de 8 para 20 matrículas de 2025 para 2026 |
| Dice 2 | 18–34 anos × semestral/anual × ≥ 2025 | Planos longos de jovens cresceram em todas as combinações |
| Pivot 1 | Unidade × ano (`FILTER`) | Mossoró cresceu 88% e João Pessoa, 46% |
| Pivot 2 | Categoria × periodicidade (`CUBE`) | Mensal é 45% das matrículas; Corporativo não tem mensal |

Para comparar o desempenho, a consulta "receita por UF, categoria e ano" foi
executada 50 vezes em cada modelo, em três rodadas
(`sql/olap/02_comparacao_tempo.sql`; saída em `docs/evidencias/04_comparacao_tempo.txt`).

| Modelo | Junções | Planejamento (ms) | Média de 50 execuções (ms) |
| --- | :---: | ---: | ---: |
| OLTP (`public`) | 3 + `EXTRACT` | 0,98 | 2,18 |
| Estrela (`dw`) | 3 | 0,85 | 2,17 |
| Floco de neve (`dwf`) | 6 | 1,36 | 2,69 |

Com 2.100 linhas em cache, estrela e OLTP empataram, e o floco foi cerca de 24%
mais lento por ter três junções a mais. A vantagem da estrela sobre o OLTP
aparece com volumes maiores e com o OLTP recebendo gravações ao mesmo tempo.
