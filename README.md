# INEScanner

App iOS con dos modos de operación:
- **INE** — extrae los datos de una INE mexicana (nombre, fecha de nacimiento, CURP, etc.) fotografiando el frente y el reverso.
- **Estado de cuenta** — selecciona un PDF desde el dispositivo (Files, iCloud Drive) para extraer las transacciones. ⚠️ El backend para este modo está pendiente de implementar (ver [Roadmap](#roadmap)).

## Arquitectura

```
iPhone (SwiftUI)
    └── captura frente + reverso con la cámara
    └── comprime y codifica en base64
    └── POST /analyze-id
            │
            ▼
API Gateway (HTTP API)
            │
            ▼
Lambda Python 3.12
    └── llama a Textract AnalyzeID
    └── devuelve campos estructurados (nombre, DOB, CURP, dirección…)
```

**Stack:**
- iOS 16+ · SwiftUI · MVVM
- AWS SAM · API Gateway HTTP API · Lambda · Amazon Textract AnalyzeID
- Python 3.12

---

## Requisitos previos

### iOS / Xcode
- Xcode 15 o superior
- iOS 16+ (simulador o dispositivo físico)
- Cuenta de desarrollador Apple si pruebas en dispositivo real

### Backend
- [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html)
- [AWS SAM CLI](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/install-sam-cli.html)
- Credenciales AWS configuradas con permisos para CloudFormation, Lambda, API Gateway, Textract e IAM

```bash
# Verificar que todo esté instalado
aws --version
sam --version
aws sts get-caller-identity
```

```bash
# Instalar SAM CLI en macOS si no lo tienes
brew install aws-sam-cli
```

---

## Puesta en marcha

### 1. Clonar el repo

```bash
git clone <url-del-repo>
cd INEScanner
```

### 2. Levantar el backend

```bash
cd backend
./up.sh
```

Al terminar, SAM imprime la URL del endpoint:

```
Outputs
--------------------------------------------------------------
Key    ApiURL
Value  https://XXXXXXXXXX.execute-api.us-east-2.amazonaws.com/prod/analyze-id
```

### 3. Configurar la URL en la app iOS

Copia el archivo de ejemplo y agrega la URL que obtuviste en el paso anterior:

```bash
cp Services/APIConfig.swift.example Services/APIConfig.swift
```

Edita `Services/APIConfig.swift`:

```swift
enum APIConfig {
    static let analyzeIDURL = URL(string: "https://XXXXXXXXXX.execute-api.us-east-2.amazonaws.com/prod/analyze-id")!
}
```

### 4. Abrir y correr en Xcode

```bash
open INEScanner.xcodeproj
```

Selecciona un simulador o dispositivo y presiona **Run** (⌘R).

> La cámara no funciona en el simulador. Para probar el flujo completo usa un dispositivo físico.

---

## Apagar y encender el backend

El backend no tiene costos fijos (Lambda y API Gateway HTTP API cobran solo por uso). Si quieres eliminarlo por completo y recrearlo después:

```bash
# Eliminar todos los recursos de AWS
cd backend
./down.sh

# Volver a levantarlo cuando lo necesites
cd backend
./up.sh
```

> Al volver a desplegarlo, la URL del API Gateway cambia. Actualiza `Services/APIConfig.swift` con la nueva URL.

---

## Estructura del proyecto

```
INEScanner/
├── INEScannerApp.swift          # Entry point (@main)
├── ContentView.swift            # Vista raíz
├── Info.plist                   # Permisos de cámara y fototeca
│
├── Models/
│   └── TextractModels.swift     # Request/Response Codable
│
├── Services/
│   ├── INEAPIService.swift      # Cliente HTTP (async/await)
│   ├── APIConfig.swift          # URL del API Gateway — excluida del repo
│   └── APIConfig.swift.example  # Plantilla para configurar la URL
│
├── ViewModels/
│   └── INEViewModel.swift       # Lógica de estado (ObservableObject)
│
├── Views/
│   ├── CameraPickerView.swift   # UIImagePickerController wrapper (cámara/fototeca)
│   ├── DocumentPickerView.swift # UIDocumentPickerViewController wrapper (PDF/archivos)
│   ├── ImageCaptureCard.swift   # Tarjeta de captura reutilizable (foto y documento)
│   └── ResultsView.swift        # Muestra los campos extraídos
│
└── backend/
    ├── template.yaml            # SAM template (infraestructura completa)
    ├── samconfig.toml           # Parámetros de deploy (stack, región)
    ├── up.sh                    # Levanta el backend en AWS
    ├── down.sh                  # Elimina todos los recursos de AWS
    ├── src/
    │   └── handler.py           # Lambda handler
    └── tests/
        └── test_handler.py      # 12 tests unitarios (sin llamadas reales a AWS)
```

---

## Tests del backend

```bash
cd backend
python -m pytest tests/ -v
```

---

## Infraestructura creada en AWS

| Recurso | Nombre |
|---|---|
| API Gateway HTTP API | `ine-scanner` (stage: `prod`) |
| Lambda | `ine-scanner-analyze-id` |
| IAM Role | `ine-scanner-lambda-role` |
| CloudWatch Log Group | `/aws/lambda/ine-scanner-analyze-id` (retención 14 días) |

Permisos IAM de la Lambda (mínimos necesarios):

```
textract:AnalyzeID          — único permiso de Textract
logs:CreateLogGroup         ┐
logs:CreateLogStream        ├ incluidos en AWSLambdaBasicExecutionRole
logs:PutLogEvents           ┘
```

---

## Seguridad

- `Services/APIConfig.swift` está en `.gitignore` — la URL del API Gateway nunca se sube al repo.
- La Lambda tiene permisos mínimos: solo `textract:AnalyzeID`.
- Las imágenes viajan por HTTPS y no se almacenan en ningún punto del backend.
- Los errores internos de AWS no se exponen al cliente.

---

## Roadmap

### Estado de cuenta bancario
La app ya permite seleccionar un PDF desde el dispositivo (modo **Estado de cuenta**). El backend para procesarlo aún no está implementado. El plan:

```
iPhone
  │  PDF → base64 → POST /analyze-statement
  ▼
API Gateway → Lambda
  │  sube el PDF a S3
  ▼
Textract StartExpenseAnalysis  (async — 10 páginas ~15-30s)
  │  SNS notifica cuando termina
  ▼
Lambda procesa GetExpenseAnalysis
  │  extrae transacciones (fecha, descripción, cargo, abono, saldo)
  ▼
Base de datos (Aurora Serverless v2 o DynamoDB)
```

**Pendiente:**
- [ ] Nuevo endpoint `/analyze-statement` en `template.yaml`
- [ ] Lambda con `StartExpenseAnalysis` + polling/SNS
- [ ] Modelo Swift `BankTransaction` y vista de resultados
- [ ] Decisión de base de datos (Aurora Serverless v2 vs DynamoDB)
