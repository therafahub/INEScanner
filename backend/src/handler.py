"""
Lambda handler — recibe imágenes base64 de la INE (frente + reverso),
llama a Textract AnalyzeID y devuelve los campos estructurados.
"""
import base64
import json
import logging
import os
import boto3
from botocore.exceptions import ClientError

logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Cliente Textract — reutilizado entre invocaciones (fuera del handler)
textract = boto3.client("textract", region_name=os.environ.get("AWS_REGION", "us-east-2"))

# ──────────────────────────────────────────────────────────────────────────────
# Tipos de campos de Textract que nos interesan para una INE mexicana
# (Textract devuelve los tipos en inglés; aquí los dejamos tal cual para que
#  el iOS los mapee a sus etiquetas en español).
# ──────────────────────────────────────────────────────────────────────────────
RELEVANT_FIELD_TYPES = {
    "FIRST_NAME",
    "LAST_NAME",
    "DATE_OF_BIRTH",
    "DATE_OF_EXPIRY",
    "DOCUMENT_NUMBER",
    "ID_TYPE",
    "ADDRESS",
    "STATE_NAME",
    "COUNTY",
    "PLACE_OF_BIRTH",
    "SEX",
    "MRZ_CODE",
}


def _image_document(image_b64: str) -> dict:
    """Convierte base64 a la estructura que espera Textract."""
    raw_bytes = base64.b64decode(image_b64)
    return {"Bytes": raw_bytes}


def _parse_identity_documents(response: dict) -> list[dict]:
    """
    Extrae los campos de todos los IdentityDocuments que devuelve Textract.
    Cada campo queda como {"type": str, "value": str, "confidence": float}.
    """
    fields: list[dict] = []

    for identity_doc in response.get("IdentityDocuments", []):
        for field in identity_doc.get("IdentityDocumentFields", []):
            field_type  = field.get("Type",  {})
            field_value = field.get("ValueDetection", {})

            type_text   = field_type.get("Text", "")
            value_text  = field_value.get("Text", "")
            confidence  = field_value.get("Confidence", 0.0)

            # Solo incluimos campos con valor y que sean de interés
            if type_text and value_text:
                fields.append({
                    "type":       type_text,
                    "value":      value_text,
                    "confidence": round(confidence, 1),
                })

    return fields


def _call_analyze_id(front_b64: str, back_b64: str) -> list[dict]:
    """
    Llama a Textract AnalyzeID con ambas caras de la INE en una sola solicitud.
    Textract acepta hasta 2 documentos por llamada.
    """
    response = textract.analyze_id(
        DocumentPages=[
            _image_document(front_b64),
            _image_document(back_b64),
        ]
    )
    return _parse_identity_documents(response)


def _cors_headers() -> dict:
    return {
        "Access-Control-Allow-Origin":  "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "Content-Type",
    }


def _response(status_code: int, body: dict) -> dict:
    return {
        "statusCode": status_code,
        "headers":    {**_cors_headers(), "Content-Type": "application/json"},
        "body":       json.dumps(body),
    }


# ──────────────────────────────────────────────────────────────────────────────
# Entry point
# ──────────────────────────────────────────────────────────────────────────────

def lambda_handler(event: dict, context) -> dict:
    # API Gateway HTTP API envía el body directamente como string.
    # Si viene base64-encoded (binario), API Gateway lo decodifica antes.
    try:
        body_raw = event.get("body", "{}")
        if event.get("isBase64Encoded", False):
            body_raw = base64.b64decode(body_raw).decode("utf-8")

        body = json.loads(body_raw)
    except (json.JSONDecodeError, ValueError) as exc:
        logger.warning("Body inválido: %s", exc)
        return _response(400, {"success": False, "errorMessage": "Body JSON inválido."})

    front_b64 = body.get("frontImage", "")
    back_b64  = body.get("backImage",  "")

    if not front_b64 or not back_b64:
        return _response(400, {
            "success":      False,
            "errorMessage": "Se requieren frontImage y backImage en el body.",
        })

    try:
        fields = _call_analyze_id(front_b64, back_b64)
        logger.info("AnalyzeID completado — %d campos extraídos", len(fields))

        return _response(200, {
            "success": True,
            "fields":  fields,
            "errorMessage": None,
        })

    except ClientError as exc:
        error_code = exc.response["Error"]["Code"]
        error_msg  = exc.response["Error"]["Message"]
        logger.error("Error de Textract [%s]: %s", error_code, error_msg)

        # No exponemos el mensaje interno de AWS al cliente
        if error_code in ("InvalidParameterException", "UnsupportedDocumentException"):
            user_msg = "La imagen no es válida o no pudo procesarse. Intenta con una foto más nítida."
        else:
            user_msg = "Error al procesar las imágenes. Intenta de nuevo."

        return _response(502, {"success": False, "errorMessage": user_msg})

    except Exception as exc:  # pylint: disable=broad-except
        logger.exception("Error inesperado: %s", exc)
        return _response(500, {"success": False, "errorMessage": "Error interno del servidor."})
