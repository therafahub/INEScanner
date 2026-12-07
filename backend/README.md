# INEScanner — Backend

API Gateway (HTTP API) + Lambda (Python 3.12) + Amazon Textract AnalyzeID.

Para instrucciones completas de setup ve al [README principal](../README.md).

## Comandos rápidos

```bash
# Levantar el backend en AWS
./up.sh

# Eliminar todos los recursos de AWS
./down.sh

# Correr tests locales
python -m pytest tests/ -v
```

## Estructura

```
backend/
├── template.yaml          # SAM template (infraestructura completa)
├── samconfig.toml         # Parámetros por defecto para sam deploy
├── up.sh                  # Build + deploy
├── down.sh                # Elimina el stack de AWS
├── src/
│   └── handler.py         # Lambda handler
└── tests/
    └── test_handler.py    # 12 tests unitarios (sin llamadas reales a AWS)
```

## Probar el endpoint manualmente

```bash
FRONT=$(base64 -i /ruta/a/ine_frente.jpg | tr -d '\n')
BACK=$(base64  -i /ruta/a/ine_reverso.jpg | tr -d '\n')

curl -X POST https://<TU_API_URL>/prod/analyze-id \
  -H "Content-Type: application/json" \
  -d "{\"frontImage\":\"$FRONT\",\"backImage\":\"$BACK\"}" | jq
```

Respuesta esperada:

```json
{
  "success": true,
  "fields": [
    { "type": "FIRST_NAME",    "value": "JUAN",         "confidence": 99.1 },
    { "type": "LAST_NAME",     "value": "PÉREZ LÓPEZ",  "confidence": 98.7 },
    { "type": "DATE_OF_BIRTH", "value": "01/01/1990",   "confidence": 97.5 }
  ],
  "errorMessage": null
}
```
