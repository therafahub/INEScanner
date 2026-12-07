#!/usr/bin/env zsh
# Elimina todos los recursos del backend en AWS (stack, Lambda, API Gateway, IAM role, logs)
set -euo pipefail

echo "⚠️  Esto eliminará el stack 'ine-scanner' y todos sus recursos en AWS."
echo "    Para volver a levantarlo: ./up.sh"
echo ""
read "confirm?¿Continuar? (s/N): "

if [[ "$confirm" != "s" && "$confirm" != "S" ]]; then
    echo "Cancelado."
    exit 0
fi

echo ""
echo "🗑️  Eliminando stack..."
sam delete --stack-name ine-scanner --region us-east-2 --no-prompts

echo ""
echo "✅ Stack eliminado. No quedan recursos facturables."
echo "   Cuando lo necesites de nuevo: ./up.sh"
