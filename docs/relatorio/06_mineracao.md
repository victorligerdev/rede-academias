## 3.6 Mineração de dados

A mineração de dados é a etapa central do processo KDD (*knowledge discovery in
databases*), que vai da seleção dos dados ao pré-processamento, à
transformação, à mineração propriamente dita e à interpretação dos padrões
(FAYYAD; PIATETSKY-SHAPIRO; SMYTH, 1996). As tarefas mais comuns são:
classificação, que prevê uma classe (árvores de decisão como C4.5);
agrupamento, que forma grupos semelhantes sem classe prévia (k-means);
associação, que encontra itens que aparecem juntos (Apriori); e regressão, que
prevê um valor numérico (regressão linear) (HAN; KAMBER; PEI, 2011).

A equipe aplicou regras de associação com o algoritmo Apriori (AGRAWAL;
SRIKANT, 1994), via biblioteca mlxtend (`mineracao/apriori.py`). Na preparação,
cada matrícula do DW virou uma cesta com categoria, pacote, periodicidade e
serviços adicionais (2.100 transações, 19 itens), convertida em matriz binária.
Com suporte mínimo de 2%, confiança mínima de 30% e lift mínimo de 1,1, e
mantendo só as regras cujo consequente é um serviço, obtiveram-se 138 conjuntos
frequentes e 45 regras (`mineracao/regras.csv`).

| Se | Então | Suporte | Confiança | Lift |
| --- | --- | ---: | ---: | ---: |
| Avaliação Física Mensal | Personal Trainer | 5,19% | 100,0% | 8,43 |
| Personal Trainer | Avaliação Física Mensal | 5,19% | 43,8% | 8,43 |
| Toalha e Kit Banho | Armário Fixo | 7,86% | 100,0% | 7,09 |
| Premium + Nutricional | Personal Trainer | 3,05% | 72,7% | 6,13 |
| Categoria Premium | Personal Trainer | 5,29% | 36,6% | 3,09 |

Três conclusões de negócio:

1. A avaliação mensal deve ser oferecida a quem tem personal, pois só 44% desses
   alunos a levam (cerca de 140 matrículas sem ela).
2. Armário e toalha devem virar um kit, já que a toalha nunca é vendida sozinha
   e 44% de quem aluga armário não a leva.
3. Campanhas de serviços devem mirar o Premium, cuja chance de contratar
   personal é 3,1 vezes a da base.

Como os dados são sintéticos, essas correlações refletem as regras da
`CargaDados`; o método, porém, é o mesmo que se aplicaria a dados reais.
