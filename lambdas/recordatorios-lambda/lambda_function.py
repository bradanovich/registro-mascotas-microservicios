import json
import logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)

def lambda_handler(event, context):
    for record in event.get("Records", []):
        mensaje = json.loads(record["body"])
        logger.info("Mensaje recibido: %s", mensaje)

        evento = mensaje.get("evento")
        if evento == "RECORDATORIO_CREADO":
            logger.info(
                "Recordatorio %s creado para la mascota %s: %s (%s)",
                mensaje.get("idRecordatorio"),
                mensaje.get("idMascota"),
                mensaje.get("titulo"),
                mensaje.get("fechaEnvio")
            )
            # Aqui puedes guardar en DynamoDB, enviar SNS/SES, etc.

    return {"statusCode": 200, "body": "OK"}
