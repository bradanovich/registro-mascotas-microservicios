<#
.SYNOPSIS
    Despliega el componente FaaS (colas SQS + Lambda + DynamoDB) del sistema
    de registro de mascotas.

.DESCRIPTION
    - Crea (si no existen) la cola SQS "mascotas-cola" y las tablas/colas base.
    - Crea la tabla DynamoDB "eventos-mascotas".
    - Empaqueta y publica el codigo de las 3 funciones Lambda.
    - Configura timeout, memoria y variable de entorno TABLE_NAME.
    - Crea/repara los event source mappings SQS -> Lambda y los habilita.

.NOTES
    Requiere AWS CLI configurado (aws configure) con permisos suficientes.
#>

[CmdletBinding()]
param(
    [string]$Region = "",
    [int]$Timeout = 30,
    [int]$Memory = 256
)

$ErrorActionPreference = "Stop"

function Get-AwsCli {
    $candidates = @(
        "aws",
        "C:\Program Files\Amazon\AWSCLIV2\aws.exe"
    )
    foreach ($c in $candidates) {
        $cmd = Get-Command $c -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
        if (Test-Path -LiteralPath $c) { return $c }
    }
    throw "No se encontro AWS CLI. Instale AWS CLI v2."
}

$aws = Get-AwsCli

if ([string]::IsNullOrWhiteSpace($Region)) {
    $Region = (& $aws configure get region 2>$null)
    if ([string]::IsNullOrWhiteSpace($Region)) { $Region = "us-east-1" }
}

$AccountId = (& $aws sts get-caller-identity --query "Account" --output text)
Write-Host "Cuenta AWS : $AccountId"
Write-Host "Region     : $Region"

$TableName = "eventos-mascotas"
$Funciones = @{
    "registro-mascota"       = "mascotas-cola"
    "registro-cita"          = "citas-cola"
    "registro-recordatorio"  = "recordatorios-cola"
}
$Colas = @("mascotas-cola", "citas-cola", "recordatorios-cola")

# ----------------------------------------------------------------------------
# 1) Colas SQS
# ----------------------------------------------------------------------------
Write-Host "`n== [1/5] Colas SQS ==" -ForegroundColor Cyan
foreach ($cola in $Colas) {
    $url = (& $aws sqs create-queue --queue-name $cola --query "QueueUrl" --output text)
    Write-Host "  $cola -> $url"
}

# ----------------------------------------------------------------------------
# 2) Tabla DynamoDB
# ----------------------------------------------------------------------------
Write-Host "`n== [2/5] Tabla DynamoDB ==" -ForegroundColor Cyan
$existe = $true
try {
    & $aws dynamodb describe-table --table-name $TableName 2>$null | Out-Null
} catch {
    $existe = $false
}

if (-not $existe) {
    & $aws dynamodb create-table `
        --table-name $TableName `
        --attribute-definitions AttributeName=eventoId,AttributeType=S `
        --key-schema AttributeName=eventoId,KeyType=HASH `
        --billing-mode PAY_PER_REQUEST | Out-Null
    & $aws dynamodb wait table-exists --table-name $TableName
    Write-Host "  Tabla $TableName creada"
} else {
    Write-Host "  Tabla $TableName ya existe"
}

# ----------------------------------------------------------------------------
# 3) Publicar codigo de las funciones
# ----------------------------------------------------------------------------
Write-Host "`n== [3/5] Codigo Lambda ==" -ForegroundColor Cyan
$raiz = Split-Path -Parent $PSCommandPath
$tmp = Join-Path $env:TEMP "faas-deploy"
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

foreach ($fn in $Funciones.Keys) {
    $origen = Join-Path $raiz "$fn\lambda_function.py"
    $work = Join-Path $tmp $fn
    New-Item -ItemType Directory -Force -Path $work | Out-Null
    Copy-Item -LiteralPath $origen -Destination (Join-Path $work "lambda_function.py") -Force
    $zip = Join-Path $tmp "$fn.zip"
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    Compress-Archive -Path (Join-Path $work "lambda_function.py") -DestinationPath $zip -Force
    $zipUri = ($zip -replace '\\', '/')
    & $aws lambda update-function-code --function-name $fn --zip-file "fileb://$zipUri" | Out-Null
    & $aws lambda wait function-updated --function-name $fn
    Write-Host "  $fn actualizada"
}

# ----------------------------------------------------------------------------
# 4) Configuracion de las funciones
# ----------------------------------------------------------------------------
Write-Host "`n== [4/5] Configuracion Lambda ==" -ForegroundColor Cyan
foreach ($fn in $Funciones.Keys) {
    & $aws lambda update-function-configuration `
        --function-name $fn `
        --timeout $Timeout `
        --memory-size $Memory `
        --environment "Variables={TABLE_NAME=$TableName}" | Out-Null
    & $aws lambda wait function-updated --function-name $fn
    Write-Host "  $fn -> TABLE_NAME=$TableName timeout=${Timeout}s mem=${Memory}MB"
}

# ----------------------------------------------------------------------------
# 5) Event source mappings SQS -> Lambda
# ----------------------------------------------------------------------------
Write-Host "`n== [5/5] Event source mappings ==" -ForegroundColor Cyan
$maps = (& $aws lambda list-event-source-mappings --query "EventSourceMappings[]" --output json) | ConvertFrom-Json

foreach ($fn in $Funciones.Keys) {
    $cola = $Funciones[$fn]
    $arn = "arn:aws:sqs:$($Region):$($AccountId):$cola"

    $actual = $maps | Where-Object { $_.FunctionArn -like "*/function/$fn" }

    foreach ($m in $actual) {
        if ($m.EventSourceArn -ne $arn) {
            & $aws lambda delete-event-source-mapping --uuid $m.UUID | Out-Null
            Write-Host "  $fn : eliminado mapping viejo ($($m.EventSourceArn))"
        }
    }

    $valido = $maps | Where-Object { $_.FunctionArn -like "*/function/$fn" -and $_.EventSourceArn -eq $arn }
    $arnMapping = $null
    if ($valido) {
        & $aws lambda update-event-source-mapping --uuid $valido.UUID --enabled | Out-Null
        $arnMapping = "habilitado ($($valido.UUID))"
    } else {
        $nuevo = (& $aws lambda create-event-source-mapping --function-name $fn --event-source-arn $arn --batch-size 10 --enabled --output json) | ConvertFrom-Json
        $arnMapping = "creado ($($nuevo.UUID))"
    }
    Write-Host "  $fn <- $cola : $arnMapping"
}

Write-Host "`nDespliegue FaaS completado." -ForegroundColor Green
