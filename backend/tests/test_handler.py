"""
Tests unitarios del handler — sin llamadas reales a AWS.
Ejecutar con: python -m pytest tests/ -v
"""
import base64
import json
import sys
import types
import unittest
from unittest.mock import MagicMock, patch

# ── Mock de boto3 antes de importar el handler ────────────────────────────────
boto3_mock = MagicMock()
sys.modules["boto3"] = boto3_mock
sys.modules["botocore"] = MagicMock()
sys.modules["botocore.exceptions"] = types.ModuleType("botocore.exceptions")

# ClientError necesita ser una clase real para poder hacer `raise ClientError`
class _ClientError(Exception):
    def __init__(self, error_response, operation_name):
        self.response = error_response
        super().__init__(error_response["Error"]["Message"])

sys.modules["botocore.exceptions"].ClientError = _ClientError

# Importa el handler DESPUÉS de parchear boto3
import importlib
handler_mod = importlib.import_module("src.handler")
lambda_handler = handler_mod.lambda_handler

# ─────────────────────────────────────────────────────────────────────────────
# Helpers
# ─────────────────────────────────────────────────────────────────────────────

TINY_JPEG_B64 = base64.b64encode(b"\xff\xd8\xff\xe0" + b"\x00" * 16).decode()

def _event(front: str = TINY_JPEG_B64, back: str = TINY_JPEG_B64) -> dict:
    return {
        "body": json.dumps({"frontImage": front, "backImage": back}),
        "isBase64Encoded": False,
    }

def _textract_response(fields: list[dict]) -> dict:
    """Construye una respuesta Textract mínima válida."""
    identity_fields = [
        {
            "Type":           {"Text": f["type"],  "Confidence": 99.0},
            "ValueDetection": {"Text": f["value"], "Confidence": f["confidence"]},
        }
        for f in fields
    ]
    return {"IdentityDocuments": [{"IdentityDocumentFields": identity_fields}]}

# ─────────────────────────────────────────────────────────────────────────────
# Tests
# ─────────────────────────────────────────────────────────────────────────────

class TestLambdaHandler(unittest.TestCase):

    def setUp(self):
        """Resetea el mock de textract antes de cada test."""
        self.textract_mock = MagicMock()
        handler_mod.textract = self.textract_mock

    # ── Caso feliz ────────────────────────────────────────────────────────────

    def test_happy_path_returns_fields(self):
        self.textract_mock.analyze_id.return_value = _textract_response([
            {"type": "FIRST_NAME", "value": "JUAN",         "confidence": 99.1},
            {"type": "LAST_NAME",  "value": "PÉREZ LÓPEZ",  "confidence": 98.7},
        ])

        result = lambda_handler(_event(), None)

        self.assertEqual(result["statusCode"], 200)
        body = json.loads(result["body"])
        self.assertTrue(body["success"])
        self.assertEqual(len(body["fields"]), 2)
        self.assertEqual(body["fields"][0]["type"], "FIRST_NAME")
        self.assertEqual(body["fields"][0]["value"], "JUAN")

    def test_happy_path_calls_analyze_id_once(self):
        self.textract_mock.analyze_id.return_value = _textract_response([])
        lambda_handler(_event(), None)
        self.textract_mock.analyze_id.assert_called_once()

    # ── Validaciones de entrada ───────────────────────────────────────────────

    def test_missing_front_image_returns_400(self):
        event = {"body": json.dumps({"backImage": TINY_JPEG_B64}), "isBase64Encoded": False}
        result = lambda_handler(event, None)
        self.assertEqual(result["statusCode"], 400)
        body = json.loads(result["body"])
        self.assertFalse(body["success"])

    def test_missing_back_image_returns_400(self):
        event = {"body": json.dumps({"frontImage": TINY_JPEG_B64}), "isBase64Encoded": False}
        result = lambda_handler(event, None)
        self.assertEqual(result["statusCode"], 400)

    def test_invalid_json_returns_400(self):
        event = {"body": "not-json", "isBase64Encoded": False}
        result = lambda_handler(event, None)
        self.assertEqual(result["statusCode"], 400)

    def test_empty_body_returns_400(self):
        event = {"body": "{}", "isBase64Encoded": False}
        result = lambda_handler(event, None)
        self.assertEqual(result["statusCode"], 400)

    # ── Errores de Textract ───────────────────────────────────────────────────

    def test_textract_invalid_parameter_returns_502(self):
        self.textract_mock.analyze_id.side_effect = _ClientError(
            {"Error": {"Code": "InvalidParameterException", "Message": "bad image"}},
            "AnalyzeID",
        )
        result = lambda_handler(_event(), None)
        self.assertEqual(result["statusCode"], 502)
        body = json.loads(result["body"])
        self.assertFalse(body["success"])
        self.assertIn("nítida", body["errorMessage"])

    def test_textract_unsupported_document_returns_502(self):
        self.textract_mock.analyze_id.side_effect = _ClientError(
            {"Error": {"Code": "UnsupportedDocumentException", "Message": "unsupported"}},
            "AnalyzeID",
        )
        result = lambda_handler(_event(), None)
        self.assertEqual(result["statusCode"], 502)

    def test_textract_generic_error_returns_502(self):
        self.textract_mock.analyze_id.side_effect = _ClientError(
            {"Error": {"Code": "InternalServerError", "Message": "oops"}},
            "AnalyzeID",
        )
        result = lambda_handler(_event(), None)
        self.assertEqual(result["statusCode"], 502)

    def test_unexpected_exception_returns_500(self):
        self.textract_mock.analyze_id.side_effect = RuntimeError("boom")
        result = lambda_handler(_event(), None)
        self.assertEqual(result["statusCode"], 500)

    # ── Headers CORS ──────────────────────────────────────────────────────────

    def test_cors_headers_present(self):
        self.textract_mock.analyze_id.return_value = _textract_response([])
        result = lambda_handler(_event(), None)
        self.assertIn("Access-Control-Allow-Origin", result["headers"])

    # ── Respuesta con campos vacíos ───────────────────────────────────────────

    def test_empty_fields_still_success(self):
        self.textract_mock.analyze_id.return_value = _textract_response([])
        result = lambda_handler(_event(), None)
        self.assertEqual(result["statusCode"], 200)
        body = json.loads(result["body"])
        self.assertTrue(body["success"])
        self.assertEqual(body["fields"], [])


if __name__ == "__main__":
    unittest.main()
