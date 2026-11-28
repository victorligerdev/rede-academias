"""Regras de associação (Apriori) sobre as matrículas do Data Warehouse.

Cada matrícula de dw.fato_matricula vira uma cesta com a categoria, o pacote e a
periodicidade do plano e os serviços adicionais contratados (tabela ponte).
A cesta é convertida em matriz binária e o Apriori (mlxtend) gera os conjuntos
frequentes e as regras. Só ficam as regras cujo consequente inclui um serviço,
que é o que a academia consegue oferecer como venda casada.

Uso:
    pip install -r mineracao/requirements.txt
    python mineracao/apriori.py

A conexão usa as variáveis PGHOST, PGPORT, PGDATABASE, PGUSER e PGPASSWORD, com
os mesmos padrões do persistence.xml (localhost:5432, academia, postgres/postgres).
Saídas: mineracao/base_cestas.csv e mineracao/regras.csv.
"""

import os
from pathlib import Path

import pandas as pd
import psycopg2
from mlxtend.frequent_patterns import apriori, association_rules
from mlxtend.preprocessing import TransactionEncoder

SUPORTE_MINIMO = 0.02
CONFIANCA_MINIMA = 0.30
LIFT_MINIMO = 1.1

PASTA = Path(__file__).resolve().parent
PREFIXO_SERVICO = "Serviço: "

CONSULTA_CESTAS = """
SELECT f.id_matricula,
       'Categoria: ' || p.categoria                    AS categoria,
       'Pacote: ' || p.pacote                          AS pacote,
       'Periodicidade: ' || initcap(p.periodicidade)   AS periodicidade,
       COALESCE(string_agg('Serviço: ' || s.nome, ';' ORDER BY s.nome), '') AS servicos
FROM dw.fato_matricula f
JOIN dw.dim_plano p ON p.sk_plano = f.sk_plano
LEFT JOIN dw.ponte_matricula_servico ps ON ps.id_matricula = f.id_matricula
LEFT JOIN dw.dim_servico s ON s.sk_servico = ps.sk_servico
GROUP BY f.id_matricula, p.categoria, p.pacote, p.periodicidade
ORDER BY f.id_matricula
"""


def conectar():
    return psycopg2.connect(
        host=os.getenv("PGHOST", "localhost"),
        port=os.getenv("PGPORT", "5432"),
        dbname=os.getenv("PGDATABASE", "academia"),
        user=os.getenv("PGUSER", "postgres"),
        password=os.getenv("PGPASSWORD", "postgres"),
    )


def carregar_cestas() -> pd.DataFrame:
    with conectar() as conexao, conexao.cursor() as cursor:
        cursor.execute(CONSULTA_CESTAS)
        colunas = [c.name for c in cursor.description]
        return pd.DataFrame(cursor.fetchall(), columns=colunas)


def montar_transacoes(cestas: pd.DataFrame) -> list[list[str]]:
    transacoes = []
    for linha in cestas.itertuples(index=False):
        itens = [linha.categoria, linha.pacote, linha.periodicidade]
        if linha.servicos:
            itens += linha.servicos.split(";")
        transacoes.append(itens)
    return transacoes


def matriz_binaria(transacoes: list[list[str]]) -> pd.DataFrame:
    codificador = TransactionEncoder()
    matriz = codificador.fit(transacoes).transform(transacoes)
    return pd.DataFrame(matriz, columns=codificador.columns_)


def texto(itens: frozenset) -> str:
    return " + ".join(sorted(itens))


def gerar_regras(matriz: pd.DataFrame) -> tuple[pd.DataFrame, pd.DataFrame]:
    frequentes = apriori(matriz, min_support=SUPORTE_MINIMO, use_colnames=True)
    regras = association_rules(frequentes, metric="confidence",
                               min_threshold=CONFIANCA_MINIMA)
    leva_a_servico = regras["consequents"].apply(
        lambda itens: any(i.startswith(PREFIXO_SERVICO) for i in itens))
    regras = regras[leva_a_servico & (regras["lift"] >= LIFT_MINIMO)]
    regras = regras.sort_values(["lift", "confidence"], ascending=False)
    return frequentes, regras.reset_index(drop=True)


def salvar(cestas: pd.DataFrame, regras: pd.DataFrame) -> None:
    cestas.to_csv(PASTA / "base_cestas.csv", index=False, encoding="utf-8")
    saida = pd.DataFrame({
        "antecedente": regras["antecedents"].apply(texto),
        "consequente": regras["consequents"].apply(texto),
        "suporte": regras["support"].round(4),
        "confianca": regras["confidence"].round(4),
        "lift": regras["lift"].round(2),
    })
    saida.to_csv(PASTA / "regras.csv", index=False, encoding="utf-8")


def main() -> None:
    cestas = carregar_cestas()
    transacoes = montar_transacoes(cestas)
    matriz = matriz_binaria(transacoes)
    frequentes, regras = gerar_regras(matriz)
    salvar(cestas, regras)

    print(f"Transações: {len(transacoes)} | itens distintos: {matriz.shape[1]}")
    print(f"Parâmetros: suporte >= {SUPORTE_MINIMO:.0%}, confiança >= "
          f"{CONFIANCA_MINIMA:.0%}, lift >= {LIFT_MINIMO}")
    print(f"Conjuntos frequentes: {len(frequentes)} | regras que levam a serviço: {len(regras)}")
    print()
    print("Top 10 regras por lift:")
    for r in regras.head(10).itertuples():
        print(f"  {texto(r.antecedents)} -> {texto(r.consequents)}"
              f"  suporte={r.support:.2%}  confiança={r.confidence:.1%}  lift={r.lift:.2f}")


if __name__ == "__main__":
    main()
