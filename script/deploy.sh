#!/bin/bash
set -e

# ========================================================
# Deploy no Azure Container Instances (App + Postgres + RabbitMQ)
# ========================================================

# 🔧 Definição dos recursos
RESOURCE_GROUP="rg-lyra"
ACR_NAME="acrclyra"
APP_NAME="aci-lyra-app"
DB_NAME="aci-lyra-db"
RABBIT_NAME="aci-lyra-rabbit"
IMAGE_NAME="lyra-app"
IMAGE_TAG="latest"

echo "=== Obtendo login server do ACR ==="
ACR_LOGIN_SERVER=$(az acr show --name $ACR_NAME --query loginServer -o tsv)

echo "=== Credenciais do ACR ==="
ACR_USER=$(az acr credential show --name $ACR_NAME --query "username" -o tsv)
ACR_PASS=$(az acr credential show --name $ACR_NAME --query "passwords[0].value" -o tsv)


# ========================================================
# 1) Postgres
# ========================================================
echo "=== Criando container do Postgres ==="
az container create \
  --resource-group $RESOURCE_GROUP \
  --name $DB_NAME \
  --image postgres:15-alpine \
  --os-type Linux \
  --cpu 1 \
  --memory 1.5 \
  --ports 5432 \
  --ip-address public \
  --environment-variables POSTGRES_USER=postgres POSTGRES_PASSWORD=postgres POSTGRES_DB=lyradb \
  --restart-policy Always

echo "=== Aguardando Postgres iniciar (35s) ==="
sleep 35

DB_IP=$(az container show -g $RESOURCE_GROUP -n $DB_NAME --query ipAddress.ip -o tsv)
echo "=== Postgres rodando em: $DB_IP ==="


# ========================================================
# 2) RabbitMQ
# ========================================================
echo "=== Criando container do RabbitMQ ==="
az container create \
  --resource-group $RESOURCE_GROUP \
  --name $RABBIT_NAME \
  --image rabbitmq:3.13-management \
  --os-type Linux \
  --cpu 1 \
  --memory 1.5 \
  --ports 5672 15672 \
  --ip-address public \
  --environment-variables RABBITMQ_DEFAULT_USER=myuser RABBITMQ_DEFAULT_PASS=secret \
  --restart-policy Always

echo "=== Aguardando RabbitMQ iniciar (25s) ==="
sleep 25

RABBIT_IP=$(az container show -g $RESOURCE_GROUP -n $RABBIT_NAME --query ipAddress.ip -o tsv)
echo "=== RabbitMQ rodando em: $RABBIT_IP ==="


# ========================================================
# 3) Aplicação LYRA
# ========================================================
# ========================================================
# 3) Aplicação LYRA
# ========================================================
echo "=== Criando container da aplicação LYRA ==="
az container create \
  --resource-group $RESOURCE_GROUP \
  --name $APP_NAME \
  --image $ACR_LOGIN_SERVER/$IMAGE_NAME:$IMAGE_TAG \
  --os-type Linux \
  --cpu 2 \
  --memory 2 \
  --ports 8080 \
  --registry-login-server $ACR_LOGIN_SERVER \
  --registry-username "$ACR_USER" \
  --registry-password "$ACR_PASS" \
  --environment-variables \
        DB_URL="jdbc:postgresql://$DB_IP:5432/lyradb" \
        DB_USER="postgres" \
        DB_PASSWORD="postgres" \
        RABBIT_HOST="$RABBIT_IP" \
        RABBIT_USER="myuser" \
        RABBIT_PASS="secret" \
        JWT_SECRET="SENHAFORTEPARAOPROD" \
        OPENAI_API_KEY="$OPENAI_API_KEY" \
  --restart-policy Always \
  --ip-address public

echo "=== Aplicação implantada com sucesso! ==="
APP_IP=$(az container show -g $RESOURCE_GROUP -n $APP_NAME --query ipAddress.ip -o tsv)

echo "==============================================="
echo " LYRA rodando em:"
echo " → http://$APP_IP:8080"
echo "==============================================="
