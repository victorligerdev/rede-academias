<!-- CAPA -->
[NOME DA INSTITUIÇÃO]
[CURSO]
Banco de Dados II – 2ª Unidade

[NOME DO INTEGRANTE 1] – Líder
[NOME DO INTEGRANTE 2] – Arquiteto de dados
[NOME DO INTEGRANTE 3] – Desenvolvedor ORM
[NOME DO INTEGRANTE 4] – Engenheiro de ETL
[NOME DO INTEGRANTE 5] – Analista de BI e mineração

REDE DE ACADEMIAS VÉRTICE:
DO SISTEMA TRANSACIONAL COM JPA/HIBERNATE AO DATA WAREHOUSE

[CIDADE]
2026

<!-- FOLHA DE ROSTO -->
(mesmos nomes e título)

Relatório técnico apresentado à disciplina Banco de Dados II,
turma ESW-NOT-PIT-6S-T1, como requisito parcial da 2ª unidade.
Professor: [NOME DO PROFESSOR]

<!-- RESUMO -->
# RESUMO

Este relatório descreve a construção, de ponta a ponta, de um sistema de
matrículas para uma rede fictícia de cinco academias no Nordeste e do Data
Warehouse alimentado por ele. Na primeira etapa, o sistema transacional (OLTP)
foi implementado em Java 8 com JPA 2.1 e Hibernate 5.2.10 sobre PostgreSQL:
11 entidades, herança JOINED, relacionamentos 1:1, 1:N bidirecional e N:N,
DAO genérico, 10 consultas JPQL e 3 consultas Criteria, além de uma carga de
cerca de 2.100 matrículas distribuídas entre novembro de 2024 e novembro de
2026. Na segunda etapa, os dados foram levados por um ETL em PL/pgSQL, com área
de staging, carga incremental e dimensão de mudança lenta tipo 2, para um
modelo estrela e um modelo floco de neve. Sobre o DW foram executadas consultas
OLAP (roll-up, drill-down, slice, dice e pivot), uma comparação de tempo entre
OLTP, estrela e floco, e uma mineração por regras de associação (Apriori), que
mostrou que quem contrata personal trainer tende a contratar também avaliação
física mensal. Cada conceito teórico é ilustrado com um trecho do sistema.

Palavras-chave: mapeamento objeto-relacional; JPA; Hibernate; Data
Warehouse; ETL; OLAP; mineração de dados.

<!-- SUMÁRIO: gerado pelo Word/Docs a partir dos títulos -->
# SUMÁRIO
1 INTRODUÇÃO
2 MAPEAMENTO OBJETO-RELACIONAL
  2.1 ORM e a impedância objeto-relacional
  2.2 OQL
  2.3 JPA 2.1
  2.4 Hibernate
3 DATA WAREHOUSING
  3.1 Data Warehouse e Data Mart
  3.2 Modelagem dimensional
  3.3 Modelos estrela e floco de neve
  3.4 ETL
  3.5 OLAP x OLTP
  3.6 Mineração de dados
4 QUESTÕES DE FIXAÇÃO
5 CONCLUSÃO
DECLARAÇÃO DE USO DE INTELIGÊNCIA ARTIFICIAL
REFERÊNCIAS
APÊNDICE A – Repositório e evidências de execução

# 1 INTRODUÇÃO

Sistemas de informação costumam ter duas necessidades que puxam o banco de
dados em direções opostas. A operação do dia a dia precisa registrar cada
matrícula e cada pagamento com rapidez e consistência. A gestão precisa olhar
para anos de histórico e responder perguntas como "qual unidade fatura mais em
planos Premium no primeiro semestre?". O primeiro tipo de uso é chamado OLTP; o
segundo, OLAP, e costuma ser atendido por um Data Warehouse (DW).

Este trabalho percorre os dois lados com um único estudo de caso: a Rede de
Academias Vértice, com unidades em Natal (Ponta Negra e Tirol), Mossoró, João
Pessoa e Recife. O fato de negócio é a matrícula de um aluno em um plano, em uma
unidade e em uma data, com suas parcelas de pagamento.

O objetivo geral é aplicar o mapeamento objeto-relacional no desenvolvimento de
uma aplicação Java e mostrar como os dados operacionais dessa aplicação se
transformam em informação analítica. Os objetivos específicos seguem o
enunciado: explicar a impedância objeto-relacional; mapear classes com JPA 2.1;
escrever consultas JPQL e Criteria; diferenciar OLTP e OLAP; projetar os modelos
estrela e floco de neve; implementar o ETL e as operações OLAP; e aplicar e
interpretar uma técnica de mineração.

O sistema foi construído em duas etapas, registradas em 36 commits no
repositório Git da equipe https://github.com/victorligerdev/rede-academias:

- Etapa 1 (OLTP): Java 8, JPA 2.1, Hibernate 5.2.10.Final, PostgreSQL e
  Maven, com menu de console para CRUD de alunos e planos e uma classe de carga
  que gera [767] alunos, 100 planos, 5 unidades, [2.100] matrículas e [4.905]
  parcelas com semente fixa.
- Etapa 2 (DW): schemas `stg` (staging e procedures), `dw` (estrela) e `dwf`
  (floco de neve) no mesmo banco, ETL em PL/pgSQL, 10 consultas OLAP,
  comparação de tempo e mineração com Apriori em Python (mlxtend).

O relatório está organizado assim: a seção 2 trata do mapeamento
objeto-relacional (ORM, OQL, JPA e Hibernate); a seção 3, de Data Warehousing
(conceitos, modelagem, ETL, OLAP e mineração); a seção 4 responde às 13
questões de fixação; a seção 5 conclui. Ao final estão a declaração de uso de
inteligência artificial, as referências e o apêndice com as evidências.
