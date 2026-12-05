## Questões 1 a 6 — dependência do enunciado oficial

A redação das questões 1 a 6 depende do item 3.2 do enunciado original **Trabalho em Equipe – Banco de Dados II (2ª Unidade)**. O plano da Etapa 3 indica a numeração e o arquivo de destino, mas termina no material do commit 43. O README identifica o bloco como ORM, JPA e Hibernate. Esses materiais não permitem confirmar os seis enunciados nem associar cada questão a um conceito específico.

### Síntese para fundamentar as respostas

Os tópicos abaixo servem de apoio à revisão. Quando o enunciado estiver disponível, a equipe deve transcrever cada questão com a numeração original e ajustar a resposta ao que foi pedido.

- **ORM e impedância objeto-relacional.** O ORM usa metadados para representar objetos em estruturas relacionais. Uma matrícula referencia um objeto `Aluno` em Java, enquanto `matricula.aluno_id` referencia uma chave no banco. A transação e a integridade referencial continuam relevantes mesmo quando a aplicação usa `persist` (JAVA COMMUNITY PROCESS, 2013).
- **OQL e JPQL.** OQL é a linguagem de consulta do padrão ODMG para seu modelo de objetos. JPQL consulta entidades e associações mapeadas pela JPA. `Aluno.porCidade` é uma consulta JPQL que navega pelo atributo embutido `endereco` (CATTELL; BARRY, 2000; JAVA COMMUNITY PROCESS, 2013).
- **Especificação e provedor.** A JPA define contratos como `EntityManager` e `EntityTransaction`. O Hibernate implementa esses contratos e gera SQL com o dialeto configurado. O provedor está declarado em `persistence.xml`; `GenericDAO` usa as interfaces JPA para persistir e atualizar entidades (HIBERNATE, 2018; JAVA COMMUNITY PROCESS, 2013).
- **Herança e objetos de valor.** A estratégia `JOINED` preserva uma chave compartilhada entre a linha de `pessoa` e a linha da subclasse, com junções ao recuperar seus dados completos. `Endereco` é embutido em `Pessoa` e `Unidade`, com colunas na tabela de cada entidade. As anotações estão no pacote `br.edu.bd2.academia.model` (JAVA COMMUNITY PROCESS, 2013).
- **Associações, cascata e carregamento.** Em `Matricula.pagamentos`, `mappedBy` identifica `Pagamento.matricula` como dono da FK. Cascata propaga operações de persistência; a remoção de órfãos trata a parcela retirada da coleção gerenciada. O fetch determina a disponibilidade dos dados da associação. São decisões independentes do mapeamento (JAVA COMMUNITY PROCESS, 2013).
- **Consultas.** `ConsultasJPQL.q3FaturamentoPorUnidade` executa uma consulta nomeada que agrupa por unidade, exclui canceladas e filtra os grupos pela soma mínima. `ConsultasCriteria.c1Contar` monta predicados a partir dos filtros preenchidos. As duas formas consultam o modelo persistente e são traduzidas pelo Hibernate (HIBERNATE, 2018; JAVA COMMUNITY PROCESS, 2013).

### Referências citadas

CATTELL, R. G. G.; BARRY, D. K. (ed.). **The Object Data Standard**: ODMG 3.0. San Francisco: Morgan Kaufmann, 2000.

HIBERNATE. **Hibernate ORM 5.2 User Guide**. [S. l.]: Red Hat, 2018. Disponível em: https://docs.hibernate.org/orm/5.2/userguide/html_single/. Acesso em: 5 dez. 2026.

JAVA COMMUNITY PROCESS. **JSR 338**: Java Persistence API, Version 2.1. [S. l.]: Oracle, 2013. Disponível em: https://jcp.org/en/jsr/detail?id=338. Acesso em: 5 dez. 2026.
