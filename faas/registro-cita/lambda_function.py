import json
import logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Funcion Lambda activada por eventos desde Amazon SQS.
# No administra servidores (FaaS/serverless) y se ejecuta solo cuando hay mensajes.


def lambda_handler(event, context):
    records = event.get("Records", [])
    logger.info("Mensajes recibidos desde SQS: %s", len(records))

    for record in records:
        payload = record.get("body", "{}")
        try:
            data = json.loads(payload)
        except Exception:
            data = {"raw": payload}

        logger.info("Evento procesado: %s", json.dumps(data, ensure_ascii=False))

    return {"statusCode": 200, "processed": len(records)}
