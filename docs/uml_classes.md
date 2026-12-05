# Diagrama UML de classes (pacote `br.edu.bd2.academia.modelo`)

11 entidades, 1 classe embutível (`Endereco`) e 6 enums. Getters e setters
omitidos. O GitHub desenha o diagrama abaixo.

```mermaid
classDiagram
    direction LR

    class Pessoa {
        <<abstract>>
        -Long id
        -String nome
        -String cpf
        -LocalDate dataNascimento
        -Sexo sexo
        -String email
        -String telefone
        -Endereco endereco
    }
    class Aluno {
        -LocalDate dataCadastro
    }
    class Funcionario {
        -Cargo cargo
        -BigDecimal salario
        -LocalDate dataAdmissao
    }
    class Endereco {
        <<embeddable>>
        -String logradouro
        -String numero
        -String bairro
        -String cidade
        -String uf
        -String cep
    }
    class FichaMedica {
        -Long id
        -BigDecimal pesoKg
        -Integer alturaCm
        -String restricoes
        -boolean aptoAtividade
        -LocalDate dataAvaliacao
    }
    class Unidade {
        -Long id
        -String nome
        -String cnpj
        -Integer capacidadeAlunos
        -LocalDate dataInauguracao
        -Endereco endereco
    }
    class CategoriaPlano {
        -Long id
        -String nome
        -String descricao
    }
    class Modalidade {
        -Long id
        -String nome
        -String descricao
    }
    class Plano {
        -Long id
        -String codigo
        -String nome
        -Periodicidade periodicidade
        -BigDecimal valorMensal
        -boolean ativo
        +getValorTotal() BigDecimal
        +adicionarModalidade(Modalidade)
    }
    class ServicoAdicional {
        -Long id
        -String nome
        -BigDecimal valorMensal
    }
    class Matricula {
        -Long id
        -LocalDate dataMatricula
        -LocalDate dataInicio
        -LocalDate dataFim
        -StatusMatricula status
        -BigDecimal valorBruto
        -BigDecimal desconto
        -BigDecimal valorLiquido
        +adicionarPagamento(Pagamento)
    }
    class Pagamento {
        -Long id
        -Integer numeroParcela
        -LocalDate dataVencimento
        -LocalDate dataPagamento
        -BigDecimal valor
        -FormaPagamento formaPagamento
        -StatusPagamento status
        -Date registradoEm
    }

    class Sexo {
        <<enumeration>>
        MASCULINO
        FEMININO
        OUTRO
    }
    class Cargo {
        <<enumeration>>
        INSTRUTOR
        RECEPCIONISTA
        CONSULTOR_VENDAS
        GERENTE
    }
    class Periodicidade {
        <<enumeration>>
        MENSAL
        TRIMESTRAL
        SEMESTRAL
        ANUAL
    }
    class StatusMatricula {
        <<enumeration>>
        ATIVA
        ENCERRADA
        CANCELADA
    }
    class FormaPagamento {
        <<enumeration>>
        PIX
        CARTAO_CREDITO
        CARTAO_DEBITO
        BOLETO
        DINHEIRO
    }
    class StatusPagamento {
        <<enumeration>>
        PAGO
        PENDENTE
        ATRASADO
        CANCELADO
    }

    Pessoa <|-- Aluno : JOINED
    Pessoa <|-- Funcionario : JOINED
    Pessoa *-- Endereco : embedded
    Unidade *-- Endereco : embedded

    Aluno "1" --> "0..1" FichaMedica : 1-1, cascade ALL
    Unidade "1" -- "*" Funcionario : bidirecional
    CategoriaPlano "1" -- "*" Plano : bidirecional
    Plano "*" -- "*" Modalidade : plano_modalidade
    Aluno "1" -- "*" Matricula : bidirecional
    Matricula "*" --> "1" Plano : plano
    Matricula "*" --> "1" Unidade : unidade
    Matricula "*" --> "0..1" Funcionario : consultor
    Matricula "*" --> "*" ServicoAdicional : matricula_servico
    Matricula "1" -- "*" Pagamento : bidirecional, cascade ALL
```

## Onde está cada requisito do item 4.2

| Requisito | Classe(s) |
| --- | --- |
| `@OneToOne` | `Aluno.fichaMedica` |
| `@OneToMany`/`@ManyToOne` bidirecional | `Matricula.pagamentos` / `Pagamento.matricula`; `Unidade.funcionarios` / `Funcionario.unidade` |
| `@ManyToMany` | `Plano.modalidades` (bidirecional), `Matricula.servicos` (unidirecional) |
| Herança | `Pessoa` → `Aluno`, `Funcionario` (`InheritanceType.JOINED`) |
| `@Embeddable` | `Endereco` em `Pessoa` e `Unidade` |
| `@Enumerated` | os 6 enums, gravados como texto (`EnumType.STRING`) |
| `@Temporal` e `java.time` | `Pagamento.registradoEm` (`@Temporal`); demais datas em `LocalDate` |
