#!/bin/bash

# Setup script for Kubernetes ConfigMaps and Secrets
# This script creates the necessary Kubernetes resources

set -e

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$( cd "${SCRIPT_DIR}/../.." && pwd )"

echo "🔧 Setting up Kubernetes ConfigMaps and Secrets..."

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl is not installed. Please install it first."
    exit 1
fi

# Check if minikube is running
if ! minikube status &> /dev/null; then
    echo "❌ Minikube is not running. Please start it first: minikube start"
    exit 1
fi

# Apply ConfigMaps
echo "📦 Creating ConfigMaps..."
kubectl apply -f "${PROJECT_ROOT}/devops/k8s/configmaps.yaml"

# Create secrets (interactive)
echo ""
echo "🔐 Creating Secrets..."
echo "Please provide the following information:"
echo ""

# Read JWT secret
read -sp "Enter JWT Secret (press Enter for default): " JWT_SECRET
JWT_SECRET=${JWT_SECRET:-"your-super-secret-jwt-key-change-this-in-production"}
echo ""

# Read OpenAI API key
read -sp "Enter OpenAI API Key (press Enter to skip): " OPENAI_KEY
OPENAI_KEY=${OPENAI_KEY:-"sk-placeholder-key"}
echo ""

# Read DB password
read -sp "Enter PostgreSQL password (press Enter for 'postgres'): " DB_PASSWORD
DB_PASSWORD=${DB_PASSWORD:-"postgres"}
echo ""

# Create secrets
echo "Creating nl-to-query-secrets..."
kubectl create secret generic nl-to-query-secrets \
  --from-literal=jwt_secret="${JWT_SECRET}" \
  --from-literal=openai_api_key="${OPENAI_KEY}" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Creating payment-ledger-secrets..."
kubectl create secret generic payment-ledger-secrets \
  --from-literal=db_password="${DB_PASSWORD}" \
  --dry-run=client -o yaml | kubectl apply -f -

echo ""
echo "✅ Kubernetes configuration complete!"
echo ""
echo "📝 Verify with:"
echo "   kubectl get configmaps"
echo "   kubectl get secrets"
