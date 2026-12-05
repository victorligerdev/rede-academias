# 5 CONCLUSÃO

O trabalho mostrou, em um mesmo domínio, os dois usos que um banco de dados
atende. No lado transacional, o JPA permitiu escrever a aplicação pensando em
objetos (Aluno, Matricula, Plano) enquanto o Hibernate cuidou das tabelas, das
chaves estrangeiras e do SQL. As escolhas de mapeamento tiveram efeito direto e
mensurável: a herança JOINED manteve o esquema normalizado, o fetch LAZY nas
associações evitou carregar o grafo inteiro em cada listagem, e o JOIN FETCH
resolveu o problema N+1 nas consultas que precisam dos dados relacionados.

No lado analítico, a mesma informação foi reorganizada para leitura. A tabela
fato com granularidade de uma matrícula, cercada pelas dimensões Tempo, Aluno,
Plano, Unidade e Consultor, respondeu em poucas linhas de SQL perguntas que no
OLTP exigiriam extrair o ano da data e atravessar quatro tabelas. O ETL provou a
carga com contagens antes e depois, manteve o histórico de endereço do aluno com
SCD tipo 2 e passou a trazer só o que mudou nas execuções seguintes. A
comparação entre estrela (3 junções) e floco de neve (6 junções) confirmou na
prática o que a literatura descreve: o floco economiza redundância, mas cobra
em junções [e em tempo: preencher com os números do commit 50].

A mineração por regras de associação encontrou um padrão útil para a área
comercial: quem contrata personal trainer tende a contratar avaliação física
mensal (lift [7,5]), o que sugere vender os dois serviços em pacote.

Como limitações, os dados são sintéticos (gerados pela classe CargaDados com
semente fixa), o que torna as correlações encontradas reflexo das regras de
geração; e a fato atualiza o status da matrícula quando ele muda no OLTP, uma
concessão à volatilidade discutida na questão 7. Como trabalhos futuros, ficam
uma segunda tabela fato para pagamentos (granularidade de parcela), a carga
incremental baseada em data de alteração em vez de identificador e a
automatização do ETL por agendamento.

# DECLARAÇÃO DE USO DE INTELIGÊNCIA ARTIFICIAL

Conforme exigido pelo enunciado, a equipe declara que utilizou ferramentas de
inteligência artificial generativa (Claude, da Anthropic) nas seguintes partes do trabalho:

- geração inicial do código Java da Etapa 1 e dos scripts SQL e Python da
  Etapa 2, depois executados, testados e ajustados pela equipe;
- rascunho do plano de commits e dos textos deste relatório, revisados e
  complementados pela equipe com os resultados da própria execução;
- [outras partes, se houver].

Todos os integrantes leram e executaram o código entregue e respondem por ele
na arguição. Os números apresentados (contagens, tempos, regras) vêm da
execução na máquina da equipe, registrada na pasta docs/evidencias.

# REFERÊNCIAS

AGRAWAL, R.; SRIKANT, R. Fast algorithms for mining association rules. In:
INTERNATIONAL CONFERENCE ON VERY LARGE DATA BASES, 20., 1994, Santiago.
Proceedings [...]. San Francisco: Morgan Kaufmann, 1994. p. 487-499.

BAUER, C.; KING, G.; GREGORY, G. Java Persistence with Hibernate. 2. ed.
Shelter Island: Manning, 2015.

CATTELL, R. G. G. et al. The Object Data Standard: ODMG 3.0. San Francisco:
Morgan Kaufmann, 2000.

ELMASRI, R.; NAVATHE, S. B. Sistemas de Banco de Dados. 7. ed. São Paulo:
Pearson, 2018.

FAYYAD, U.; PIATETSKY-SHAPIRO, G.; SMYTH, P. From data mining to knowledge
discovery in databases. AI Magazine, v. 17, n. 3, p. 37-54, 1996.

HAN, J.; KAMBER, M.; PEI, J. Data Mining: Concepts and Techniques. 3. ed.
Waltham: Morgan Kaufmann, 2011.

HIBERNATE. Hibernate ORM 5.2 User Guide. [S. l.]: Red Hat, 2017. Disponível em:
https://docs.jboss.org/hibernate/orm/5.2/userguide/html_single/Hibernate_User_Guide.html.
Acesso em: 4 dez. 2026.

INMON, W. H. Building the Data Warehouse. 4. ed. Indianapolis: Wiley, 2005.

JAVA COMMUNITY PROCESS. JSR 338: Java Persistence API, Version 2.1. [S. l.]:
Oracle, 2013. Disponível em: https://jcp.org/en/jsr/detail?id=338. Acesso em:
4 dez. 2026.

KEITH, M.; SCHINCARIOL, M. Pro JPA 2 in Java EE 8. 3. ed. New York: Apress,
2018.

KIMBALL, R.; ROSS, M. The Data Warehouse Toolkit. 3. ed. Indianapolis: Wiley,
2013.

# APÊNDICE A – REPOSITÓRIO E EVIDÊNCIAS DE EXECUÇÃO

Repositório: https://github.com/victorligerdev/rede-academias

| Evidência | Arquivo |
| --- | --- |
| Totais do OLTP e saída das 13 consultas JPA | docs/evidencias/01_consultas_jpa.txt |
| Validação da carga do DW | docs/evidencias/02_validacao_dw.txt |
| Consultas OLAP | docs/evidencias/03_consultas_olap.txt |
| Comparação de tempo OLTP x estrela x floco | docs/evidencias/04_comparacao_tempo.txt |
| Saída do Apriori | docs/evidencias/05_mineracao.txt |
| Diagramas | docs/uml_classes.md, docs/modelo_relacional.md, docs/modelo_estrela.md, docs/modelo_floco.md |
