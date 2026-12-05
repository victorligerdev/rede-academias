# 2 MAPEAMENTO OBJETO-RELACIONAL

## 2.1 ORM e a impedância objeto-relacional

O mapeamento objeto-relacional (ORM, de *object-relational mapping*) estabelece correspondências entre o modelo de objetos da aplicação e o esquema de um banco relacional. O provedor usa esses metadados para materializar entidades a partir de consultas e sincronizar alterações do contexto de persistência com o banco. As decisões sobre identidade, integridade referencial, limites de transação e dados que devem ser carregados continuam fazendo parte do projeto da aplicação (HIBERNATE, 2018).

A impedância objeto-relacional decorre das diferenças entre os dois modelos. Um objeto pode conter outros objetos, manter referências navegáveis e pertencer a uma hierarquia de classes. No banco relacional, os dados são representados por relações, com chaves para identificar linhas e estabelecer vínculos. Além disso, duas referências Java podem apontar para instâncias distintas que representam a mesma identidade persistente. A chave primária identifica essa entidade no banco, e um mesmo contexto de persistência mantém uma única instância gerenciada por identidade persistente (JAVA COMMUNITY PROCESS, 2013).

Na Rede de Academias Vértice, uma referência ao aluno é parte do objeto `Matricula`. O mapeamento abaixo associa essa referência à coluna `matricula.aluno_id`, cuja chave estrangeira aponta para `aluno.pessoa_id`.

**Listagem 1 – Associação da matrícula ao aluno**

```java
@ManyToOne(fetch = FetchType.LAZY, optional = false)
@JoinColumn(name = "aluno_id")
private Aluno aluno;
```

Fonte: `src/main/java/br/edu/bd2/academia/model/Matricula.java`.

A herança apresenta outra diferença. `Aluno` estende `Pessoa` em Java. No PostgreSQL, os atributos comuns ficam em `pessoa` e os específicos em `aluno`. A estratégia `JOINED` liga as linhas pela chave compartilhada. O agrupamento de atributos também pode ter granularidade diferente. `Endereco` é um objeto em Java, mas seus campos são colunas das tabelas que o incorporam, `pessoa` e `unidade`. Esses mapeamentos estão nas entidades e no script `sql/ddl_oltp.sql`.

## 2.2 OQL

A *Object Query Language* (OQL) integra o padrão ODMG 3.0. É uma linguagem declarativa de consulta sobre o modelo de objetos do ODMG, com sintaxe inspirada em SQL. Permite navegar por referências, operar sobre coleções e obter objetos, valores ou estruturas como resultado. A navegação se expressa em termos de atributos e relacionamentos do modelo de objetos (CATTELL; BARRY, 2000).

A *Java Persistence Query Language* (JPQL) é definida pela especificação JPA e opera sobre seu esquema abstrato de persistência, formado por entidades, atributos e associações persistentes. Compartilha com a OQL a navegação por caminhos e uma sintaxe semelhante à de SQL, mas tem gramática e semântica próprias. Neste projeto, o Hibernate traduz as consultas JPQL executadas pelo `EntityManager` em SQL para o PostgreSQL. OQL é abordada como conceito teórico (JAVA COMMUNITY PROCESS, 2013).

**Listagem 2 – Consulta JPQL por cidade**

```jpql
SELECT a FROM Aluno a WHERE a.endereco.cidade = :cidade ORDER BY a.nome
```

Fonte: consulta nomeada `Aluno.porCidade`, em `src/main/java/br/edu/bd2/academia/model/Aluno.java`.

A expressão `a.endereco.cidade` percorre um atributo embutido e chega à coluna de cidade em `pessoa`. A consulta devolve entidades `Aluno` e recebe o filtro por parâmetro nomeado.

### Referências citadas

CATTELL, R. G. G.; BARRY, D. K. (ed.). **The Object Data Standard**: ODMG 3.0. San Francisco: Morgan Kaufmann, 2000.

HIBERNATE. **Hibernate ORM 5.2 User Guide**. [S. l.]: Red Hat, 2018. Disponível em: https://docs.hibernate.org/orm/5.2/userguide/html_single/. Acesso em: 5 dez. 2026.

JAVA COMMUNITY PROCESS. **JSR 338**: Java Persistence API, Version 2.1. [S. l.]: Oracle, 2013. Disponível em: https://jcp.org/en/jsr/detail?id=338. Acesso em: 5 dez. 2026.
