#!/usr/bin/env zsh
# Levanta el backend completo: build + deploy
set -euo pipefail

echo "🔨 Building..."
sam build

echo "🚀 Deploying..."
sam deploy

echo ""
echo "✅ Backend listo. Copia la ApiURL de arriba y pégala en Services/APIConfig.swift"
