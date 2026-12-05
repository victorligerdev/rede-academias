# Demonstração da matrícula JPA ao DW

Use uma base de demonstração já populada, com o DW instalado e a carga inicial concluída. Execute os comandos na raiz do repositório. Use as mesmas credenciais e o mesmo banco para JPA e `psql`. Os comandos usam a configuração padrão de host, porta, banco e usuário de `src/main/resources/META-INF/persistence.xml`. Para o Hibernate 5.2.10.Final, prefira o JDK 8 no ensaio.

Se estiver usando o JDK 21, adicione `--add-opens=java.base/java.lang=ALL-UNNAMED` às opções da JVM que executa o console. Em PowerShell, antes de iniciar o Maven, use `$env:MAVEN_OPTS += ' --add-opens=java.base/java.lang=ALL-UNNAMED'`. O perfil `java9mais` do POM fornece as dependências de JAXB.

## 1. Conferir a base antes da apresentação

```powershell
mvn compile
psql -X -h localhost -p 5432 -U postgres -d academia -v ON_ERROR_STOP=1
```

Mantenha a sessão do `psql` aberta para as verificações. Se o OLTP já estiver populado e o DW ainda precisar ser instalado, execute `\i sql/dw/instalar.sql` no ensaio e faça a carga inicial com `CALL stg.executar_etl();`. Confira que houve uma execução inicial concluída. Evite gravações concorrentes durante a demonstração.

```sql
SELECT id_execucao, tipo, fim, ultimo_id_matricula
FROM stg.execucao_etl
WHERE fim IS NOT NULL
ORDER BY id_execucao DESC
LIMIT 5;

SELECT a.pessoa_id AS id_aluno, p.nome
FROM public.aluno a JOIN public.pessoa p ON p.id = a.pessoa_id
ORDER BY a.pessoa_id LIMIT 5;
SELECT id, codigo, nome, periodicidade, valor_mensal
FROM public.plano WHERE ativo ORDER BY id LIMIT 5;
SELECT id, nome FROM public.unidade ORDER BY id;
```

Escolha um aluno sintético, um plano ativo e uma unidade. Use os IDs retornados. Reserve a opção 5 do menu e o modo `carga` para preparação de uma base descartável, pois apagam os dados operacionais. O script `sql/dw/12_demo_incremental.sql` insere a matrícula por SQL e demonstraria outro fluxo.

## 2. Cadastrar a matrícula no console

Em outro terminal, execute `mvn exec:java`. Na tela **Rede de Academias Vértice**, escolha **7 - Cadastrar matrícula**.

1. Digite os IDs do aluno, do plano ativo e da unidade.
2. Confira a linha de resumo e responda `s` à confirmação. O cadastro usa a data corrente, status `ATIVA` e o valor total do plano pela periodicidade. A matrícula deste fluxo fica sem desconto, parcelas, serviços adicionais e consultor.
3. Anote o número em **Matrícula salva com id**. A mensagem é exibida após a confirmação da transação feita por `MatriculaDAO`.

## 3. Mostrar o OLTP e a ausência no DW antes da carga

Volte ao `psql`. Na linha abaixo, substitua o número de exemplo pelo ID que saiu no console.

```sql
\set matricula_id 123
SELECT id, aluno_id, plano_id, unidade_id, data_matricula, status, valor_liquido
FROM public.matricula WHERE id = :matricula_id;

SELECT id_matricula
FROM dw.fato_matricula WHERE id_matricula = :matricula_id;
```

A primeira consulta deve retornar uma linha e a segunda, zero. Se a matrícula já constar na fato, confira o ID e se outra sessão executou o ETL.

## 4. Executar o ETL e conferir a fato

```sql
CALL stg.executar_etl();

SELECT id_execucao, tipo, inicio, fim, ultimo_id_matricula
FROM stg.execucao_etl
WHERE id_execucao = currval(pg_get_serial_sequence('stg.execucao_etl', 'id_execucao'));

SELECT etapa, tabela, linhas_antes, linhas_depois
FROM stg.log_etl
WHERE id_execucao = currval(pg_get_serial_sequence('stg.execucao_etl', 'id_execucao'))
ORDER BY etapa, tabela;

SELECT f.id_matricula, a.id_origem AS aluno_id, p.id_origem AS plano_id,
       u.id_origem AS unidade_id, t.data, f.status, f.valor_liquido
FROM dw.fato_matricula f
JOIN dw.dim_aluno a ON a.sk_aluno = f.sk_aluno
JOIN dw.dim_plano p ON p.sk_plano = f.sk_plano
JOIN dw.dim_unidade u ON u.sk_unidade = f.sk_unidade
JOIN dw.dim_tempo t ON t.sk_tempo = f.sk_tempo
WHERE f.id_matricula = :matricula_id;
```

Mostre a execução `INCREMENTAL` concluída e compare a linha da fato ao registro do OLTP pelo mesmo ID, pela data, pelo status e pelo valor. As dimensões usam chaves próprias e conservam os IDs de origem usados na comparação. As contagens do log cobrem a execução inteira e podem incluir outras mudanças pendentes.

## Contingência

No ensaio, capture em sequência a confirmação da opção 7, a linha do OLTP, a consulta vazia no DW, a saída do ETL incremental e a consulta final pelo mesmo ID. Use somente dados sintéticos nas capturas. Se o console falhar depois de confirmar o cadastro, consulte o OLTP antes de tentar de novo para evitar outra matrícula. Se o ambiente ao vivo estiver indisponível, apresente as capturas do ensaio como evidência gravada. Sem esse registro, apresente a consulta de uma matrícula já carregada como exemplo de rastreabilidade e informe que o cadastro e o ETL ao vivo não foram demonstrados.
