
param(
    [string]$Servidor = "localhost",
    [int]$Porta = 5432,
    [string]$Banco = "academia",
    [string]$Usuario = "postgres",
    [string]$Senha = "postgres"
)

$raiz = Split-Path -Parent $PSScriptRoot
Set-Location $raiz
$pasta = Join-Path $raiz "docs\evidencias"
New-Item -ItemType Directory -Force -Path $pasta | Out-Null

$utf8 = New-Object System.Text.UTF8Encoding($false)
[Console]::OutputEncoding = $utf8
$OutputEncoding = $utf8
$env:PGPASSWORD = $Senha
$env:PGCLIENTENCODING = "UTF8"
$env:PYTHONIOENCODING = "utf-8"

# Roda um programa e devolve a saida (normal e de erro) como linhas de texto.
function Executar([string]$exe, [string[]]$argumentos) {
    $anterior = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $saida = @(& $exe @argumentos 2>&1 | ForEach-Object { $_.ToString() })
        $codigo = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $anterior
    }
    if ($codigo -ne 0) {
        throw ("Falha ao executar " + $exe + " (codigo " + $codigo + "):`n" + ($saida -join "`n"))
    }
    return $saida
}

function Psql([string[]]$extra) {
    $base = @("-X", "-h", $Servidor, "-p", [string]$Porta, "-U", $Usuario, "-d", $Banco, "-v", "ON_ERROR_STOP=1")
    return Executar "psql.exe" ($base + $extra)
}

function Salvar([string]$arquivo, [string]$titulo, [string]$comando, [string[]]$linhas) {
    $cabecalho = @(
        "# Evidencia: $titulo",
        "# Gerado em: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')",
        "# Comando: $comando",
        ""
    )
    [System.IO.File]::WriteAllLines((Join-Path $pasta $arquivo), [string[]]($cabecalho + $linhas), $utf8)
    Write-Host "  ok: docs/evidencias/$arquivo"
}

$falhas = @()
function Etapa([string]$nome, [scriptblock]$acao) {
    Write-Host $nome
    try { & $acao }
    catch {
        Write-Host ("  ERRO: " + $_.Exception.Message) -ForegroundColor Red
        $script:falhas += $nome
    }
}

Etapa "1/5 Totais do OLTP e consultas JPA" {
    $sqlTotais = "SELECT 'Unidade' AS entidade, count(*) AS total FROM unidade " +
        "UNION ALL SELECT 'Funcionario', count(*) FROM funcionario " +
        "UNION ALL SELECT 'Aluno', count(*) FROM aluno " +
        "UNION ALL SELECT 'FichaMedica', count(*) FROM ficha_medica " +
        "UNION ALL SELECT 'Modalidade', count(*) FROM modalidade " +
        "UNION ALL SELECT 'CategoriaPlano', count(*) FROM categoria_plano " +
        "UNION ALL SELECT 'Plano', count(*) FROM plano " +
        "UNION ALL SELECT 'ServicoAdicional', count(*) FROM servico_adicional " +
        "UNION ALL SELECT 'Matricula', count(*) FROM matricula " +
        "UNION ALL SELECT 'Pagamento', count(*) FROM pagamento"
    $totais = Psql @("-c", $sqlTotais)

    # JDK 9 ou superior precisa desta opcao para o Hibernate 5.2
    $linhaJava = Executar "java" @("-version") | Where-Object { $_ -match 'version "' } | Select-Object -First 1
    if ($linhaJava -match 'version "(\d+)' -and [int]$Matches[1] -ge 9) {
        if ("$env:MAVEN_OPTS" -notmatch "add-opens") {
            $env:MAVEN_OPTS = ("$env:MAVEN_OPTS --add-opens=java.base/java.lang=ALL-UNNAMED").Trim()
        }
    }
    $consultas = Executar "mvn" @("-q", "-B", "exec:java", "-Dexec.args=consultas")
    $linhas = @("== Totais do banco (OLTP) ==") + $totais + @("", "== Consultas JPQL 1 a 10 e Criteria 1 a 3 ==") + $consultas
    Salvar "01_consultas_jpa.txt" "totais do OLTP e consultas JPA" "psql (totais) + mvn exec:java -Dexec.args=consultas" $linhas
}

Etapa "2/5 Validacao da carga do DW" {
    $saida = Psql @("-f", "sql/dw/11_validacao.sql")
    Salvar "02_validacao_dw.txt" "validacao da carga do DW" "psql -f sql/dw/11_validacao.sql" $saida
}

Etapa "3/5 Consultas OLAP" {
    $saida = Psql @("-f", "sql/olap/01_consultas_olap.sql")
    Salvar "03_consultas_olap.txt" "consultas OLAP" "psql -f sql/olap/01_consultas_olap.sql" $saida
}

Etapa "4/5 Comparacao de tempo OLTP x estrela x floco" {
    $saida = Psql @("-f", "sql/olap/02_comparacao_tempo.sql")
    Salvar "04_comparacao_tempo.txt" "comparacao de tempo OLTP x estrela x floco" "psql -f sql/olap/02_comparacao_tempo.sql" $saida
}

Etapa "5/5 Mineracao de dados (Apriori)" {
    if (Get-Command python -ErrorAction SilentlyContinue) { $python = "python" }
    elseif (Get-Command py -ErrorAction SilentlyContinue) { $python = "py" }
    else { throw "Python nao encontrado no PATH." }
    $env:PGHOST = $Servidor
    $env:PGPORT = [string]$Porta
    $env:PGDATABASE = $Banco
    $env:PGUSER = $Usuario
    $saida = Executar $python @("mineracao/apriori.py")
    Salvar "05_mineracao.txt" "saida do Apriori" "python mineracao/apriori.py" $saida
}

Write-Host ""
if ($falhas.Count -gt 0) {
    Write-Host ("Etapas com erro: " + ($falhas -join "; ")) -ForegroundColor Red
    exit 1
}
Write-Host "Evidencias geradas em docs/evidencias/."