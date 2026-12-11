import json
import logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)

def lambda_handler(event, context):
    for record in event.get("Records", []):
        mensaje = json.loads(record["body"])
        logger.info("Mensaje recibido: %s", mensaje)

        evento = mensaje.get("evento")
        if evento == "CITA_CREADA":
            logger.info(
                "Cita %s creada para la mascota %s el %s a las %s con el veterinario %s",
                mensaje.get("idCita"),
                mensaje.get("idMascota"),
                mensaje.get("fecha"),
                mensaje.get("hora"),
                mensaje.get("veterinario")
            )
            # Aqui puedes guardar en DynamoDB, enviar SNS/SES, etc.

    return {"statusCode": 200, "body": "OK"}
