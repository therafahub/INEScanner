# INE Scanner — Backend

API Gateway (HTTP API) + Lambda (Python 3.12) + Amazon Textract AnalyzeID.

## Estructura

```
backend/
├── template.yaml          # SAM template (infraestructura completa)
├── samconfig.toml         # Parámetros por defecto para sam deploy
├── src/
│   └── handler.py         # Lambda handler
└── tests/
    └── test_handler.py    # 12 tests unitarios (sin llamadas reales a AWS)
```

## Requisitos previos

```bash
# AWS CLI v2
aws --version

# AWS SAM CLI
sam --version

# Credenciales configuradas
aws sts get-caller-identity
```

Si no tienes SAM CLI:
```bash
brew install aws-sam-cli   # macOS
```

## Deploy

```bash
cd backend

# Primera vez (crea el bucket S3 de artefactos y el stack)
sam build
sam deploy --guided

# Siguientes deploys
sam build && sam deploy
```

`sam deploy --guided` te pregunta:
- **Stack Name**: `ine-scanner` (ya configurado en samconfig.toml)
- **Region**: `us-east-1` (cámbialo si prefieres otra región)
- El resto acepta los valores por defecto.

Al finalizar, SAM imprime los outputs:

```
Outputs
-----------------------------------------------------------
Key    ApiURL
Value  https://abc123def4.execute-api.us-east-1.amazonaws.com/prod/analyze-id
```

**Esa URL es la que pegas en `INEAPIService.swift`.**

## Tests locales

```bash
cd backend
python -m pytest tests/ -v
```

## Probar el endpoint manualmente

```bash
# Codifica una imagen de prueba
FRONT=$(base64 -i /path/a/ine_frente.jpg | tr -d '\n')
BACK=$(base64  -i /path/a/ine_reverso.jpg | tr -d '\n')

curl -X POST https://<TU_URL>/prod/analyze-id \
  -H "Content-Type: application/json" \
  -d "{\"frontImage\":\"$FRONT\",\"backImage\":\"$BACK\"}" | jq
```

Respuesta esperada:
```json
{
  "success": true,
  "fields": [
    { "type": "FIRST_NAME",    "value": "JUAN",          "confidence": 99.1 },
    { "type": "LAST_NAME",     "value": "PÉREZ LÓPEZ",   "confidence": 98.7 },
    { "type": "DATE_OF_BIRTH", "value": "01/01/1990",    "confidence": 97.5 }
  ],
  "errorMessage": null
}
```

## Infraestructura creada

| Recurso | Nombre |
|---|---|
| API Gateway HTTP API | `INEApi` (stage: `prod`) |
| Lambda | `ine-scanner-analyze-id` |
| IAM Role | `ine-scanner-lambda-role` |
| CloudWatch Log Group | `/aws/lambda/ine-scanner-analyze-id` (14 días) |

### Permisos IAM de la Lambda (mínimos)

```
textract:AnalyzeID    — única acción de Textract necesaria
logs:CreateLogGroup   — incluido en AWSLambdaBasicExecutionRole
logs:CreateLogStream  ┘
logs:PutLogEvents     ┘
```

## Eliminar el stack

```bash
sam delete --stack-name ine-scanner
```
