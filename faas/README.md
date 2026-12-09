# FaaS - Funciones Serverless del sistema de registro de mascotas

Este directorio contiene las funciones **AWS Lambda** que implementan el componente
**FaaS (Function as a Function / serverless)** del sistema, integradas con colas **SQS**
y la tabla **DynamoDB** `eventos-mascotas`.

## Arquitectura de eventos

```
mascotas       --(MASCOTA_CREADA)------> mascotas-cola      --> Lambda registro-mascota      --+
citas          --(CITA_CREADA)--------> citas-cola         --> Lambda registro-cita         --+--> DynamoDB (eventos-mascotas)
recordatorios  --(RECORDATORIO_CREADO)-> recordatorios-cola --> Lambda registro-recordatorio --+
```

Cada microservicio publica un evento en su cola SQS al crear una entidad
(`MensajeSqsService`). Un *event source mapping* de Lambda consume la cola y el
handler `lambda_function.py` persiste el evento en DynamoDB, dejando trazabilidad
completa y permitiendo procesos posteriores (notificaciones, paneles, auditoría).

## Contenido

| Carpeta | Función Lambda | Cola origen |
|---|---|---|
| `registro-mascota/` | `registro-mascota` | `mascotas-cola` |
| `registro-cita/` | `registro-cita` | `citas-cola` |
| `registro-recordatorio/` | `registro-recordatorio` | `recordatorios-cola` |

El handler es idéntico en las tres funciones: el tipo de evento se distingue por el
campo `evento` del mensaje, por lo que el código es reutilizable.

## Variables de entorno de la función

| Variable | Valor | Descripción |
|---|---|---|
| `TABLE_NAME` | `eventos-mascotas` | Tabla DynamoDB destino |

El rol de ejecución (`LabRole`) necesita permisos `dynamodb:PutItem` y permisos de
consumo de SQS (`sqs:ReceiveMessage`, `sqs:DeleteMessage`, `sqs:GetQueueAttributes`).

## Despliegue

Desde la raíz del proyecto, con AWS CLI ya configurado:

```powershell
./faas/deploy-faas.ps1
```

El script:

1. Crea la cola `mascotas-cola` (idempotente).
2. Crea la tabla DynamoDB `eventos-mascotas` (si no existe).
3. Empaqueta y actualiza el código de las tres funciones Lambda.
4. Ajusta timeout/memoria y la variable `TABLE_NAME`.
5. Crea/repara los *event source mappings* SQS → Lambda y los deja habilitados.

## Prueba rápida

```powershell
$aws = "C:\Program Files\Amazon\AWSCLIV2\aws.exe"
& $aws sqs send-message --queue-url https://sqs.us-east-1.amazonaws.com/382862961819/mascotas-cola `
    --message-body '{"evento":"MASCOTA_CREADA","idMascota":1,"nombre":"Luna","idDueno":1}'
Start-Sleep -Seconds 5
& $aws dynamodb scan --table-name eventos-mascotas --query "Count"
```
