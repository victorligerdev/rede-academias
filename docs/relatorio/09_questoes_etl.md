### Questão 7 – Não volatilidade e variação no tempo do DW

Inmon (2005) descreve o Data Warehouse como não volátil e variante no tempo. **Não volátil** quer dizer que os dados, depois de carregados, não são alterados nem apagados pelos usuários e pelas aplicações: o OLTP faz `INSERT`, `UPDATE` e `DELETE` a cada transação, enquanto o DW só recebe cargas em lote e é lido por consultas. **Variante no tempo** quer dizer que o DW guarda o histórico: cada fato está ligado a uma data, e os valores antigos continuam disponíveis, em vez de serem substituídos pelos atuais.

No trabalho, a não volatilidade aparece assim:

- os schemas `dw` e `dwf` só são escritos por `stg.executar_etl()`; a aplicação JPA nunca os acessa;
- as consultas OLAP (`sql/olap/`) só fazem `SELECT`;
- nenhuma linha da fato é apagada.

Há uma concessão. A fato atualiza o status e os valores de uma matrícula quando eles mudam no OLTP (por exemplo, de ATIVA para CANCELADA), e as dimensões de tipo 1 sobrescrevem o valor antigo. Mesmo assim, quem escreve é só o ETL, em lote, e a fato continua com uma linha por matrícula.

A variação no tempo aparece de duas formas. Toda linha da fato aponta para `dim_tempo`, que tem uma linha por dia. E a dimensão Aluno guarda as versões do endereço com `data_inicio`, `data_fim` e `atual` (SCD tipo 2). Se um aluno de Natal se muda para Recife, o OLTP sobrescreve o endereço, mas o DW passa a ter duas linhas para ele, e as matrículas antigas continuam ligadas a Natal:

```sql
SELECT id_origem, sk_aluno, cidade, uf, data_inicio, data_fim, atual
FROM dw.dim_aluno
WHERE id_origem IN (SELECT id_origem FROM dw.dim_aluno
                    GROUP BY id_origem HAVING count(*) > 1)
ORDER BY id_origem, data_inicio;
```

### Questão 10 – Chaves substitutas

Chave substituta (*surrogate key*) é um inteiro sem significado de negócio, gerado pelo próprio DW, usado como chave primária das dimensões no lugar da chave do sistema de origem (KIMBALL; ROSS, 2013). No trabalho, são as colunas `sk_*` (`sk_aluno`, `sk_plano`, `sk_unidade`, `sk_consultor`, `sk_servico`), do tipo `SERIAL`; a chave do OLTP fica guardada em `id_origem`. Elas são usadas por quatro motivos:

1. **Versões do mesmo registro.** No SCD tipo 2, um aluno precisa de mais de uma linha, e a chave do OLTP (`id_origem`) se repetiria. Com a chave substituta, cada versão tem a sua, e cada matrícula aponta para a versão certa.
2. **Independência do OLTP.** O DW não depende dos `id` da aplicação, que podem mudar: a carga de dados da Etapa 1 recria os cadastros, e, em uma empresa real, uma fonte poderia ser trocada ou outras fontes poderiam ser somadas, cada uma com chaves diferentes (ELMASRI; NAVATHE, 2018).
3. **Membros especiais.** A chave −1 representa o "Não informado": a matrícula sem consultor entra na fato com `sk_consultor = -1`, e a junção não perde a linha.
4. **Junções mais leves.** Inteiros pequenos ocupam pouco espaço na fato e tornam as junções mais rápidas do que chaves compostas ou textuais.

A fato guarda só chaves substitutas. A troca é feita no ETL, que localiza cada dimensão pela chave de origem:

```sql
JOIN dw.dim_plano   p ON p.id_origem = m.plano_id
JOIN dw.dim_unidade u ON u.id_origem = m.unidade_id
LEFT JOIN dw.dim_consultor c ON c.id_origem = m.consultor_id   -- sem consultor: sk_consultor = -1
```

A exceção é `sk_tempo`, uma chave inteligente no formato AAAAMMDD (por exemplo, 20261128), que facilita filtros por período e já vem pronta na geração da dimensão. A rastreabilidade é mantida porque `id_origem` e o `id_matricula` (dimensão degenerada) permitem voltar de qualquer linha do DW ao registro do OLTP.