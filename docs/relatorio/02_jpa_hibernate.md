## 2.3 JPA 2.1

A Java Persistence API (JPA) 2.1, definida pela JSR 338, especifica metadados de mapeamento, operações de persistência, estados das entidades e mecanismos de consulta. O `EntityManager` é a interface de acesso ao contexto de persistência. Entidades novas tornam-se gerenciadas com `persist`. Em uma atualização com `merge`, o estado é copiado para uma instância gerenciada, que é retornada pela operação. A sincronização com o banco ocorre no *flush*, que pode acontecer antes do fim da transação (JAVA COMMUNITY PROCESS, 2013).

No projeto, `JPAUtil` mantém uma `EntityManagerFactory` para a unidade `academiaPU`. Os DAOs recebem um `EntityManager`. `GenericDAO.salvar` chama `persist` dentro de uma transação local, que é confirmada ao final ou revertida em caso de erro se ainda estiver ativa. `AlunoDAO`, `PlanoDAO` e `MatriculaDAO` especializam o DAO genérico.

**Listagem 3 – Estratégia de herança da entidade de base**

```java
@Entity
@Table(name = "pessoa")
@Inheritance(strategy = InheritanceType.JOINED)
public abstract class Pessoa {
```

Fonte: `src/main/java/br/edu/bd2/academia/model/Pessoa.java` (trecho da declaração).

`Pessoa.id` usa `@Id` e `GenerationType.IDENTITY`. `Aluno` e `Funcionario` herdam a identidade e declaram `@PrimaryKeyJoinColumn(name = "pessoa_id")`. No esquema relacional, a chave de cada linha da subclasse também referencia `pessoa.id`. Os atributos comuns ficam em uma tabela compartilhada, e recuperar os dados completos de uma subclasse requer combinar as tabelas. O CPF tem restrição de unicidade própria. `Endereco`, marcado com `@Embeddable`, compartilha a identidade da entidade que o contém e tem seus campos gravados na tabela dela. Os enums usam `EnumType.STRING`. Por exemplo, o status da matrícula é gravado como `ATIVA`, o que torna o dado legível, mas exige preservar ou migrar o valor gravado em caso de renomeação da constante.

| Cardinalidade | Mapeamento no projeto |
| --- | --- |
| 1:1 | `Aluno.fichaMedica` é opcional. A FK única `aluno.ficha_medica_id` restringe a ficha a um aluno. |
| 1:N | `Matricula.pagamentos` é o lado inverso, marcado com `mappedBy = "matricula"`. Há cascata e remoção de órfãos nessa coleção. |
| N:1 | `Pagamento.matricula` controla a FK `pagamento.matricula_id`. Em `Matricula`, aluno, plano e unidade são obrigatórios. O consultor é opcional. |
| N:N | `Plano.modalidades` é o lado dono de `plano_modalidade`, com lado inverso em `Modalidade.planos`. `Matricula.servicos` é unidirecional e usa `matricula_servico`. |

`Matricula.adicionarPagamento` acrescenta a parcela à coleção e preenche a referência à matrícula no objeto `Pagamento`. A primeira operação mantém a navegação em Java, e a segunda estabelece o valor usado na chave estrangeira.

## 2.4 Hibernate

O Hibernate ORM é o provedor que interpreta os mapeamentos, implementa o contexto de persistência e gera e executa SQL pelo JDBC (HIBERNATE, 2018). O `pom.xml` fixa `hibernate-core:5.2.10.Final` e o driver `postgresql:42.1.4`, com compilação direcionada a Java 8. O arquivo `src/main/resources/META-INF/persistence.xml` declara JPA 2.1, o provedor `org.hibernate.jpa.HibernatePersistenceProvider`, transações `RESOURCE_LOCAL` e o dialeto `PostgreSQL95Dialect`. O banco configurado é `academia`. A propriedade `hibernate.hbm2ddl.auto=update` permite ao provedor criar ou ajustar estruturas no OLTP ao iniciar. A exibição de SQL está desativada por padrão.

O mapeamento de `LocalDate` usado em `Matricula.dataMatricula` é suportado pelo Hibernate 5.2. O suporte padronizado a tipos de data e hora do Java 8 passou a integrar a JPA 2.2. Já `Pagamento.registradoEm` usa `java.util.Date` com `@Temporal(TemporalType.TIMESTAMP)` (HIBERNATE, 2018).

As associações N:1 de `Matricula` pedem carregamento tardio com `FetchType.LAZY`. Na JPA, `LAZY` é uma indicação ao provedor e `EAGER` exige que o atributo esteja disponível quando a entidade for retornada, sem impor uma estratégia de SQL. Acessar individualmente uma associação tardia de cada elemento de uma lista pode causar o problema N+1, em que à consulta inicial se somam consultas para as associações. `ConsultasJPQL.q2HistoricoDoAluno` traz plano, unidade e pagamentos com *fetch joins*. O `LEFT JOIN FETCH` preserva matrículas sem pagamentos. `DISTINCT` evita repetir a matrícula no resultado quando há várias parcelas. Nesse método, os aliases usados nos *fetch joins* são aceitos pelo Hibernate e excedem a gramática de *fetch join* da JPA 2.1 (JAVA COMMUNITY PROCESS, 2013).

As consultas também podem ser construídas pela Criteria API. Em `ConsultasCriteria.c1Contar`, `CriteriaBuilder` compõe uma contagem a partir de `Root<Matricula>` e os predicados são acrescentados conforme os campos preenchidos em `FiltroMatricula`. O tipo do resultado é `Long`, mas caminhos como `m.get("status")` ainda usam nomes de atributos em texto. O console expõe dez consultas JPQL e três Criteria nas opções 3 e 4 de `Main`.

### Referências citadas

HIBERNATE. **Hibernate ORM 5.2 User Guide**. [S. l.]: Red Hat, 2018. Disponível em: https://docs.hibernate.org/orm/5.2/userguide/html_single/. Acesso em: 5 dez. 2026.

JAVA COMMUNITY PROCESS. **JSR 338**: Java Persistence API, Version 2.1. [S. l.]: Oracle, 2013. Disponível em: https://jcp.org/en/jsr/detail?id=338. Acesso em: 5 dez. 2026.
