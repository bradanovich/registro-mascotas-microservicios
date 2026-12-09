# =============================================================================
# Despliegue FaaS (SQS + Lambda) para AWS Academy Learner Lab
# Idempotente: crea lo que falta y actualiza lo existente.
# Requisitos: AWS CLI v2 configurado (credenciales temporales del lab).
# =============================================================================
$ErrorActionPreference = "Stop"
$Region  = "us-east-1"
$Account = "382862961819"
$RoleArn = "arn:aws:iam::${Account}:role/LabRole"

$queues = @("mascotas-cola", "citas-cola", "recordatorios-cola")
$functions = @(
  @{ Name = "registro-mascota";      Queue = "mascotas-cola" },
  @{ Name = "registro-cita";         Queue = "citas-cola" },
  @{ Name = "registro-recordatorio"; Queue = "recordatorios-cola" }
)

Write-Host "== 1) Colas SQS =="
foreach ($q in $queues) {
  $exists = (aws sqs get-queue-url --queue-name $q --region $Region --query QueueUrl --output text 2>$null)
  if (-not $exists -or $exists -eq "None") {
    Write-Host "  Creando cola $q ..."
    aws sqs create-queue --queue-name $q --region $Region | Out-Null
  } else {
    Write-Host "  Cola ya existe: $q"
  }
}

function Wait-LambdaUpdated($fn) {
  aws lambda wait function-updated --function-name $fn --region $Region 2>$null
}

Write-Host "== 2) Codigo Lambda =="
foreach ($f in $functions) {
  $fn   = $f.Name
  $dir  = Join-Path $PSScriptRoot $fn
  $zip  = Join-Path $dir "function.zip"
  if (Test-Path $zip) { Remove-Item -Force $zip }
  Compress-Archive -Path (Join-Path $dir "lambda_function.py") -DestinationPath $zip -Force
  Write-Host "  Actualizando codigo de $fn ..."
  aws lambda update-function-code --function-name $fn --zip-file "fileb://$zip" --region $Region | Out-Null
  Wait-LambdaUpdated $fn
  Write-Host "  Configurando $fn ..."
  aws lambda update-function-configuration --function-name $fn --runtime python3.12 --handler lambda_function.lambda_handler `
    --role $RoleArn --timeout 30 --memory-size 256 --region $Region | Out-Null
  Wait-LambdaUpdated $fn
}

Write-Host "== 3) Mapeo de eventos SQS -> Lambda =="
foreach ($f in $functions) {
  $fn  = $f.Name
  $q   = $f.Queue
  $qArn = "arn:aws:sqs:${Region}:${Account}:$q"
  $mapping = (aws lambda list-event-source-mappings --function-name $fn --event-source-arn $qArn --region $Region `
    --query "EventSourceMappings[0].UUID" --output text 2>$null)
  if (-not $mapping -or $mapping -eq "None") {
    $any = (aws lambda list-event-source-mappings --function-name $fn --region $Region `
      --query "EventSourceMappings[0].UUID" --output text 2>$null)
    if ($any -and $any -ne "None") {
      Write-Host "  Actualizando mapping existente de $fn -> $q"
      aws lambda update-event-source-mapping --uuid $any --event-source-arn $qArn --enabled --region $Region | Out-Null
    } else {
      Write-Host "  Creando mapping $fn -> $q"
      aws lambda create-event-source-mapping --function-name $fn --event-source-arn $qArn --batch-size 10 --enabled --region $Region | Out-Null
    }
  } else {
    Write-Host "  Habilitando mapping $fn -> $q"
    aws lambda update-event-source-mapping --uuid $mapping --enabled --region $Region | Out-Null
  }
}

Write-Host "== Despliegue FaaS completado =="
