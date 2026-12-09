"""
Funcion FaaS (AWS Lambda) consumidora de colas SQS del sistema de registro de mascotas.

Recibe eventos publicados por los microservicios (mascotas, citas y recordatorios)
y persiste cada evento en la tabla DynamoDB "eventos-mascotas" para su trazabilidad
y explotacion posterior (por ejemplo, un panel de monitoreo o procesos batch).

Se reutiliza el mismo handler para las tres funciones (registro-mascota,
registro-cita y registro-recordatorio); la distincion del tipo de evento se hace
mediante el campo "evento" del mensaje.

Variables de entorno:
    TABLE_NAME  Nombre de la tabla DynamoDB (por defecto "eventos-mascotas").
"""

import json
import logging
import os
import uuid
from datetime import datetime, timezone

import boto3
from botocore.exceptions import ClientError

logger = logging.getLogger()
logger.setLevel(logging.INFO)

_TABLE_NAME = os.environ.get("TABLE_NAME", "eventos-mascotas")
_dynamodb = boto3.resource("dynamodb")
_table = _dynamodb.Table(_TABLE_NAME)

ID_FIELDS = ("idMascota", "idCita", "idRecordatorio", "idDueno")


def _parse_record(record):
    """Obtiene el cuerpo JSON de un registro SQS."""
    body = record.get("body")
    if isinstance(body, str):
        return json.loads(body)
    if isinstance(body, dict):
        return body
    return {}


def _identificadores(mensaje):
    """Extrae los identificadores de negocio presentes en el mensaje."""
    return {
        campo: mensaje[campo]
        for campo in ID_FIELDS
        if mensaje.get(campo) is not None
    }


def _persistir(mensaje):
    """Guarda el evento en DynamoDB y devuelve la clave generada."""
    evento = mensaje.get("evento", "DESCONOCIDO")
    identificadores = _identificadores(mensaje)
    sufijo_ids = "_".join(str(v) for v in identificadores.values()) or "sin-id"
    evento_id = f"{evento}#{sufijo_ids}#{uuid.uuid4().hex}"

    item = {
        "eventoId": evento_id,
        "evento": evento,
        "identificadores": identificadores,
        "payloadJson": json.dumps(mensaje, ensure_ascii=False),
        "fechaRegistro": datetime.now(timezone.utc).isoformat(),
    }
    _table.put_item(Item=item)
    return evento_id


def lambda_handler(event, context):
    procesados = 0
    errores = 0

    for record in event.get("Records", []):
        try:
            mensaje = _parse_record(record)
            if not mensaje:
                logger.warning("Registro sin cuerpo valido: %s", record.get("messageId"))
                continue
            evento_id = _persistir(mensaje)
            procesados += 1
            logger.info("Evento persistido en DynamoDB: %s", evento_id)
        except (ClientError, ValueError) as exc:
            errores += 1
            logger.exception("Error procesando mensaje: %s", exc)

    logger.info("Procesados=%s Errores=%s", procesados, errores)
    return {"statusCode": 200, "procesados": procesados, "errores": errores}
