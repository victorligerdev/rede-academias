# 3 DATA WAREHOUSING

## 3.1 Data Warehouse e Data Mart

Inmon (2005) define o Data Warehouse como uma coleção de dados orientada a
assunto, integrada, não volátil e variante no tempo, que apoia a tomada de
decisão. No trabalho, cada característica aparece assim:

- Orientado a assunto: o DW trata de um assunto, as matrículas da rede, e não
  das telas da aplicação (cadastro de aluno, cadastro de plano).
- Integrado: os dados chegam padronizados pelo ETL (UF em maiúsculas, nomes
  com a mesma grafia, nulos trocados por "Não informado"), como se viessem de
  várias fontes.
- Não volátil: depois de carregados, os dados são lidos, não editados pelos
  usuários; a carga só acrescenta (detalhes na questão 7).
- Variante no tempo: toda linha da fato tem uma data (dimensão Tempo) e a
  dimensão Aluno guarda versões antigas do endereço com data de início e fim.

Um Data Mart é um subconjunto do DW voltado a um departamento ou assunto. Inmon
defende construir primeiro o DW corporativo normalizado e derivar dele os Data
Marts (abordagem top-down). Kimball e Ross (2013) propõem o caminho inverso:
construir Data Marts dimensionais por processo de negócio, ligados por
dimensões conformadas (as mesmas dimensões usadas por vários fatos), no que
chamam de barramento do DW (bottom-up). O trabalho segue Kimball: o schema `dw`
é um Data Mart de matrículas, e uma futura fato de pagamentos reaproveitaria as
dimensões Tempo, Aluno, Plano e Unidade.

## 3.2 Modelagem dimensional

A modelagem dimensional organiza os dados em fatos e dimensões (KIMBALL; ROSS,
2013):

- Fato: o evento de negócio que se quer medir. Aqui, a matrícula
  (`dw.fato_matricula`).
- Dimensão: o contexto do fato, que responde quem, o quê, onde e quando. Aqui,
  Aluno (quem), Plano (o quê), Unidade (onde), Tempo (quando) e Consultor
  (quem vendeu).
- Medida: o valor numérico do fato, que se soma ou se calcula. Aqui,
  quantidade, meses, qtd_servicos, valor_plano, valor_servicos, valor_bruto,
  desconto e valor_liquido, além das derivadas valor_mensal_liquido e
  percentual_desconto. As seis medidas de valor e a quantidade são aditivas
  (podem ser somadas em qualquer dimensão); percentual_desconto e
  valor_mensal_liquido não são, e por isso as consultas usam a média delas.
- Granularidade: o que uma linha da fato representa. Aqui, uma matrícula (ver
  questão 8). O id da matrícula fica na fato como dimensão degenerada: um
  atributo de dimensão sem tabela própria.
- Chave substituta (surrogate key): inteiro sem significado gerado pelo DW
  (`sk_aluno`, `sk_plano`), usado no lugar da chave do OLTP (ver questão 10).
  A exceção é `sk_tempo`, uma chave inteligente no formato AAAAMMDD.

As dimensões de mudança lenta (SCD) tratam um atributo que muda no OLTP. No
tipo 1 o valor novo sobrescreve o antigo e o histórico se perde; foi usado em
Plano, Unidade, Consultor e Serviço, e no nome do aluno, porque corrigir um
nome errado não deve criar histórico. No tipo 2 a mudança encerra a versão
atual (`data_fim`, `atual = false`) e cria uma nova linha com nova chave
substituta. Foi usado no endereço do aluno (bairro, cidade, UF): se um aluno
de Natal se muda para Recife, as matrículas antigas continuam contando para
Natal, e as novas para Recife.

Como uma matrícula pode ter vários serviços adicionais, a relação N:N entre a
fato e a dimensão Serviço foi resolvida com a tabela ponte
`dw.ponte_matricula_servico`, a mesma que alimenta a mineração.

## 3.3 Modelos estrela e floco de neve

No modelo estrela, a fato fica no centro e cada dimensão é uma única tabela
desnormalizada ligada diretamente a ela. Em `dw.dim_unidade`, por exemplo,
cidade e UF são colunas da própria dimensão (Figura [N],
`docs/modelo_estrela.md`).

No floco de neve, as dimensões são normalizadas em hierarquias. No schema
`dwf`, três dimensões foram quebradas: Aluno → Cidade → Estado, Unidade →
Cidade → Estado (Cidade e Estado compartilhadas) e Plano → Categoria
(Figura [N], `docs/modelo_floco.md`). O floco foi carregado a partir da estrela,
com as mesmas chaves substitutas, para que os dois tenham os mesmos números e a
diferença fique só na estrutura.

| Critério | Estrela | Floco de neve |
| --- | --- | --- |
| Estrutura | Dimensões desnormalizadas | Dimensões normalizadas em hierarquias |
| Junções (receita por UF, categoria e ano) | 3 | 6 |
| Redundância | "RN" e "Natal" repetidos em cada aluno e unidade | Cada cidade e estado gravados uma vez |
| Consultas | Mais simples de escrever e de entender | Mais longas, mais junções |
| Desempenho | Geralmente melhor em leitura | Pode ser mais lento pelas junções extras |
| Manutenção | Mudar o nome de um estado altera várias linhas | Altera uma linha só |
| Quando usar | Padrão para consultas OLAP e ferramentas de BI | Dimensões muito grandes, hierarquias compartilhadas, espaço limitado |

Kimball e Ross (2013) recomendam a estrela como padrão e o floco apenas em
casos específicos, porque o espaço economizado nas dimensões é pequeno perto
do tamanho da fato. No trabalho, a dimensão Estado do floco tem [3] linhas e a
Cidade [4]: a economia é desprezível, enquanto as junções dobram.
