# Roteiro dos slides – Rede de Academias Vértice

Apresentação de 20 minutos: 15 de exposição e demonstração, 5 de arguição.
Todos os integrantes apresentam. Cada slide tem o tempo e quem fala.

| # | Slide | Conteúdo | Tempo | Quem fala |
| --- | --- | --- | --- | --- |
| 1 | Capa | Rede de Academias Vértice: do OLTP com JPA/Hibernate ao Data Warehouse. Equipe, papéis e repositório | 0:30 | Líder |
| 2 | O problema | Rede com 5 unidades em RN, PB e PE; fato: matrícula e pagamento de planos; duas etapas | 1:00 | Líder |
| 3 | Arquitetura | OLTP (Java 8, JPA 2.1, Hibernate 5.2.10, PostgreSQL) → ETL em PL/pgSQL → DW (estrela e floco) → OLAP e Apriori | 1:00 | Líder |
| 4 | Modelo de classes | Diagrama UML: 11 entidades, herança JOINED, Endereco embutido, 1:1, 1:N bidirecional e N:N | 1:30 | Arquiteto |
| 5 | Mapeamento JPA | Anotações principais, LAZY em todas as associações, cascade só nas composições, GenericDAO | 1:30 | Desenvolvedor ORM |
| 6 | Consultas | As 13 consultas (10 JPQL + 3 Criteria) por requisito; exemplo de JOIN FETCH e da Criteria com filtros dinâmicos | 1:30 | Desenvolvedor ORM |
| 7 | Modelagem dimensional | Grão: uma linha por matrícula; estrela com 5 dimensões e 10 medidas; floco com Cidade → Estado e Categoria | 1:30 | Arquiteto |
| 8 | ETL | Staging, chaves substitutas, nulos, padronização, medidas derivadas, incremental, SCD 2 (aluno 36), contagens | 1:30 | Engenheiro de ETL |
| 9 | Demonstração ao vivo | Inserção de matrícula pela aplicação JPA → `CALL stg.executar_etl();` → nova linha em `dw.fato_matricula` (roteiro em `demo.md`) | 2:30 | Engenheiro de ETL e Desenvolvedor ORM |
| 10 | OLAP | Uma consulta por operação e os achados: +71% de receita, RN com 64%, Premium com 26% da receita | 1:00 | Analista de BI |
| 11 | Estrela x floco | 3 x 6 junções; floco 24% mais lento; por que a estrela é o padrão | 0:30 | Analista de BI |
| 12 | Mineração | Apriori: 2.100 cestas, 45 regras; Personal → Avaliação (lift 8,43) e as 3 conclusões de negócio | 1:00 | Analista de BI |
| 13 | Conclusão | O que aprendemos, limitações (dados sintéticos, status atualizado na fato) e trabalhos futuros | 0:30 | Líder |
| 14 | Perguntas | Agradecimento e espaço para a arguição | — | Todos |

Dicas:

- Ensaiar a demonstração antes, com o banco carregado, e ter prints de reserva caso algo falhe ao vivo.
- Cada integrante deve saber explicar também os slides dos outros: na arguição o professor pergunta qualquer
  parte a qualquer pessoa (ver `arguicao.md`).
- Usar as figuras do relatório final (UML, estrela, floco e gráfico de receita) em vez de redesenhar.
