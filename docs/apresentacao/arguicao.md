# Preparação para a arguição

Estas perguntas são propostas de ensaio com base no código e no plano da Etapa 3. A redação oficial das questões 1 a 6 depende do enunciado original.

## ORM e persistência

**Onde aparece a impedância objeto-relacional?** Em Java, `Matricula` referencia um objeto `Aluno`. No PostgreSQL, `matricula.aluno_id` guarda uma chave estrangeira. O provedor usa o mapeamento para fazer a correspondência.

**O que diferencia OQL de JPQL?** OQL consulta o modelo de objetos do padrão ODMG. JPQL consulta as entidades e associações definidas na JPA. `Aluno.porCidade` usa JPQL e navega por `a.endereco.cidade`.

**Qual é a função de JPA e qual é a de Hibernate?** A JPA 2.1 define o contrato. O Hibernate ORM 5.2.10.Final fornece o provedor configurado em `academiaPU` e executa SQL no PostgreSQL pelo JDBC.

**Como o cadastro confirma que a matrícula foi gravada?** A opção 7 monta a entidade com referências válidas e usa `MatriculaDAO.salvar`. O DAO genérico chama `persist` em uma transação local. O console imprime o ID após o retorno do commit.

**Como funciona a herança JOINED?** Os dados comuns ficam em `pessoa`. `aluno.pessoa_id` e `funcionario.pessoa_id` são simultaneamente PK e FK para `pessoa.id`. Recuperar os atributos completos da subclasse exige combinar as tabelas.

**Por que Endereco é embutido?** Seus campos pertencem a `Pessoa` ou `Unidade` e são gravados nas tabelas dessas entidades. O endereço não possui identidade persistente própria.

**Como são persistidos enums e datas?** `EnumType.STRING` guarda o nome da constante, como `ATIVA`. Hibernate 5.2 suporta `LocalDate`. `Pagamento.registradoEm` usa `java.util.Date` com `@Temporal(TIMESTAMP)`.

**Como o esquema garante o 1:1 da ficha médica?** `Aluno` possui a FK única e opcional `ficha_medica_id`. O mapeamento tem cascata e remoção de órfão.

**Quem controla a associação entre matrícula e pagamento?** `Pagamento.matricula` corresponde à FK. `Matricula.pagamentos` usa `mappedBy`. `adicionarPagamento` ajusta a coleção e a referência à matrícula.

**Onde estão os relacionamentos N:N?** `Plano.modalidades` usa `plano_modalidade` e é bidirecional. `Matricula.servicos` usa `matricula_servico` e é unidirecional.

**O que causa N+1 e como o histórico trata isso?** Ler associações tardias para cada item de uma lista pode disparar várias consultas adicionais. Q2 busca plano, unidade e pagamentos junto ao histórico. O `LEFT JOIN FETCH` inclui matrículas sem parcelas e o `DISTINCT` evita repetir as que têm várias.

**O que Criteria acrescenta ao projeto?** Em `c1Contar`, a aplicação só adiciona os predicados correspondentes aos filtros preenchidos. Já Q3 chama uma consulta nomeada com agrupamento por unidade e `HAVING` sobre a soma.

## Integração e análise

**Onde termina o OLTP e começa o DW?** A JPA grava em `public.matricula`. A procedure `stg.executar_etl()` extrai, transforma e carrega os modelos analíticos nos esquemas `dw` e `dwf`, no mesmo PostgreSQL.

**O que é incremental nessa carga?** `06_extracao.sql` seleciona matrículas acima do último ID concluído e matrículas carregadas com status diferente do OLTP. Os cadastros são extraídos por inteiro para detectar mudanças nas dimensões. Uma edição isolada no preço de uma matrícula antiga não é critério de extração.

**Como provar que foi a mesma matrícula?** Compare `public.matricula.id` com `dw.fato_matricula.id_matricula` e confira data, valor e status. `stg.execucao_etl` identifica a execução e `stg.log_etl` registra as contagens por etapa.

**Qual é o grão da fato?** Uma linha por matrícula. Serviços ficam em uma tabela ponte. Parcelas têm outro grão e, se fossem juntadas diretamente para somar vendas, poderiam multiplicar o valor da matrícula.

**Para que servem as chaves substitutas e o SCD tipo 2?** A dimensão Aluno pode ter mais de uma linha para o mesmo `id_origem`. Mudanças em bairro, cidade ou UF criam uma versão com novo `sk_aluno`. A fato aponta para uma versão e conserva esse vínculo quando se carrega uma atualização de status.

**Qual é a diferença entre estrela e floco no projeto?** A estrela mantém UF e cidade na dimensão Unidade e categoria dentro de Plano. O floco usa dimensões relacionadas para esses atributos, acrescentando junções à consulta comparativa de `sql/olap/02_comparacao_tempo.sql`.

**O que demonstram OLAP e Apriori?** As consultas OLAP agregam ou filtram as matrículas por dimensões. O Apriori, em `mineracao/apriori.py`, trabalha com cestas de serviços para encontrar associações. Suporte mede a frequência conjunta, confiança mede a frequência condicional e lift compara essa confiança com a frequência do consequente. Os dados são sintéticos.

## Registro para a declaração de uso de IA

A equipe deve incorporar à declaração final o uso do Codex (OpenAI) na redação das entregas ORM, na alteração do cadastro JPA de matrícula e na revisão técnica. A validação final do relatório, do código e das evidências cabe aos integrantes.
