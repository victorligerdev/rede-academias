# Modelo relacional OLTP (schema `public`)

Tabelas criadas pelo Hibernate (`hbm2ddl.auto = update`) a partir das
entidades. O DDL completo está em `sql/ddl_oltp.sql` (commit 18). São 13
tabelas: 11 entidades e 2 tabelas associativas dos `@ManyToMany`.

```mermaid
erDiagram
    PESSOA ||--o| ALUNO : "herança JOINED"
    PESSOA ||--o| FUNCIONARIO : "herança JOINED"
    FICHA_MEDICA |o--|| ALUNO : "1:1"
    UNIDADE ||--o{ FUNCIONARIO : "lotação"
    CATEGORIA_PLANO ||--o{ PLANO : "categoria"
    PLANO ||--o{ PLANO_MODALIDADE : ""
    MODALIDADE ||--o{ PLANO_MODALIDADE : ""
    ALUNO ||--o{ MATRICULA : "aluno"
    PLANO ||--o{ MATRICULA : "plano"
    UNIDADE ||--o{ MATRICULA : "unidade"
    FUNCIONARIO |o--o{ MATRICULA : "consultor"
    MATRICULA ||--o{ MATRICULA_SERVICO : ""
    SERVICO_ADICIONAL ||--o{ MATRICULA_SERVICO : ""
    MATRICULA ||--o{ PAGAMENTO : "parcelas"

    PESSOA {
        bigint id PK
        varchar nome
        varchar cpf UK
        date data_nascimento
        varchar sexo
        varchar email
        varchar telefone
        varchar logradouro
        varchar numero
        varchar bairro
        varchar cidade
        varchar uf
        varchar cep
    }
    ALUNO {
        bigint pessoa_id PK,FK
        date data_cadastro
        bigint ficha_medica_id FK,UK
    }
    FUNCIONARIO {
        bigint pessoa_id PK,FK
        varchar cargo
        numeric salario
        date data_admissao
        bigint unidade_id FK
    }
    FICHA_MEDICA {
        bigint id PK
        numeric peso_kg
        int altura_cm
        varchar restricoes
        boolean apto_atividade
        date data_avaliacao
    }
    UNIDADE {
        bigint id PK
        varchar nome UK
        varchar cnpj
        int capacidade_alunos
        date data_inauguracao
        varchar logradouro
        varchar bairro
        varchar cidade
        varchar uf
    }
    CATEGORIA_PLANO {
        bigint id PK
        varchar nome UK
        varchar descricao
    }
    MODALIDADE {
        bigint id PK
        varchar nome UK
        varchar descricao
    }
    PLANO {
        bigint id PK
        varchar codigo UK
        varchar nome
        varchar periodicidade
        numeric valor_mensal
        boolean ativo
        bigint categoria_id FK
    }
    PLANO_MODALIDADE {
        bigint plano_id PK,FK
        bigint modalidade_id PK,FK
    }
    SERVICO_ADICIONAL {
        bigint id PK
        varchar nome UK
        numeric valor_mensal
    }
    MATRICULA {
        bigint id PK
        bigint aluno_id FK
        bigint plano_id FK
        bigint unidade_id FK
        bigint consultor_id FK
        date data_matricula
        date data_inicio
        date data_fim
        varchar status
        numeric valor_bruto
        numeric desconto
        numeric valor_liquido
    }
    MATRICULA_SERVICO {
        bigint matricula_id PK,FK
        bigint servico_id PK,FK
    }
    PAGAMENTO {
        bigint id PK
        bigint matricula_id FK
        int numero_parcela
        date data_vencimento
        date data_pagamento
        numeric valor
        varchar forma_pagamento
        varchar status
        timestamp registrado_em
    }
```

## Do objeto para a tabela

| No modelo de objetos | No modelo relacional |
| --- | --- |
| Herança `Pessoa` → `Aluno`, `Funcionario` (JOINED) | `aluno.pessoa_id` e `funcionario.pessoa_id` são PK e FK para `pessoa.id` |
| `Endereco` embutido | Colunas `logradouro` a `cep` dentro de `pessoa` e de `unidade` |
| `Aluno.fichaMedica` (1:1) | FK única `aluno.ficha_medica_id` |
| `Plano.modalidades` (N:N) | Tabela associativa `plano_modalidade` |
| `Matricula.servicos` (N:N) | Tabela associativa `matricula_servico` |
| `Matricula.pagamentos` (1:N, `mappedBy`) | FK `pagamento.matricula_id`; o lado dono é `Pagamento` |
| Enums com `EnumType.STRING` | Colunas `varchar` com o nome da constante (`ATIVA`, `PIX`) |
| `Plano.getValorTotal()` | Não vira coluna: é calculado em Java |

O esquema está na 3ª forma normal: não há grupos repetidos (as N:N viraram
tabelas próprias), todo atributo depende da chave inteira e não há
dependência transitiva (a categoria do plano fica em `categoria_plano`, não
repetida em cada plano). A única redundância aceita de propósito é
`matricula.valor_liquido`, que poderia ser calculado (bruto − desconto), mas é
gravado para preservar o valor da venda mesmo que as regras de preço mudem.
