#!/bin/bash
set -e

# =================================================
# Build da imagem Docker no Azure Container Registry
# =================================================

# 🔧 Nomes dos recursos (troque se quiser)
RESOURCE_GROUP="rg-lyra"
ACR_NAME="acrclyra"
IMAGE_NAME="lyra-app"
IMAGE_TAG="latest"
LOCATION="brazilsouth"

echo "=== Criando Resource Group (se não existir) ==="
az group create \
  --name $RESOURCE_GROUP \
  --location $LOCATION \
  --output none

echo "=== Criando Azure Container Registry (se não existir) ==="
az acr create \
  --resource-group $RESOURCE_GROUP \
  --name $ACR_NAME \
  --sku Basic \
  --admin-enabled true \
  --only-show-errors || true

echo "=== Buildando imagem da aplicação usando ACR Tasks ==="
az acr build \
  --registry $ACR_NAME \
  --image $IMAGE_NAME:$IMAGE_TAG \
  .

echo "=== Build finalizado! ==="
echo "Imagem disponível em:"
echo "$ACR_NAME.azurecr.io/$IMAGE_NAME:$IMAGE_TAG"
