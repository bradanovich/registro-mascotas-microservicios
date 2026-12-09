# Componente FaaS (Serverless) - SQS + AWS Lambda

Esta carpeta implementa el criterio IE18 (Serverless / FaaS) con un flujo
**basado en colas**: un microservicio publica un evento en Amazon SQS y una
funcion AWS Lambda lo consume y lo procesa.

## Arquitectura

```
Mascotas MS  --(evento)-->  SQS mascotas-cola       --(trigger)--> Lambda registro-mascota
Citas MS     --(evento)-->  SQS citas-cola           --(trigger)--> Lambda registro-cita
Recordatorios--(evento)-->  SQS recordatorios-cola   --(trigger)--> Lambda registro-recordatorio
```

- **Escalabilidad automatica:** Lambda escala segun la cantidad de mensajes en la cola.
- **Desac acoplamiento:** los microservicios no dependen de la disponibilidad de la Lambda.
- **Tolerancia a fallos:** los mensajes permanecen en SQS si el consumidor falla.

## Recursos (AWS Academy Learner Lab)

- Region: `us-east-1`
- Colas SQS: `mascotas-cola`, `citas-cola`, `recordatorios-cola`
- Funciones Lambda: `registro-mascota`, `registro-cita`, `registro-recordatorio`
- Rol de ejecucion: `LabRole` (obligatorio en Learner Lab)

## Despliegue

Desde la raiz del proyecto (con credenciales del lab configuradas en AWS CLI):

```powershell
powershell -ExecutionPolicy Bypass -File .\faas\deploy-faas.ps1
```

El script es idempotente: crea las colas si faltan, actualiza el codigo de las
Lambdas y habilita los event source mappings.

## Prueba rapida

```bash
# Enviar un evento de prueba a la cola de mascotas
aws sqs send-message \
  --queue-url https://sqs.us-east-1.amazonaws.com/382862961819/mascotas-cola \
  --message-body '{"evento":"MASCOTA_REGISTRADA","idMascota":1}'

# Revisar logs de la Lambda
aws logs tail /aws/lambda/registro-mascota --since 10m
```
