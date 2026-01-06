#!/bin/bash

# Manual deployment script (alternative to Jenkins)
# Usage: ./devops/scripts/deploy-service.sh <repository> <branch>
# Example: ./devops/scripts/deploy-service.sh nl-to-query-backend main

set -e

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$( cd "${SCRIPT_DIR}/../.." && pwd )"

if [ $# -lt 2 ]; then
    echo "Usage: $0 <repository> <branch>"
    echo "Repositories: nl-to-query-backend, nl-to-query-frontend, payment-ledger"
    exit 1
fi

REPOSITORY=$1
BRANCH=$2

echo "🚀 Deploying ${REPOSITORY} from branch ${BRANCH}..."

# Determine repository path
case $REPOSITORY in
    nl-to-query-backend)
        REPO_PATH="${PROJECT_ROOT}/nl-to-query/backend"
        DEPLOYMENT_FILE="${PROJECT_ROOT}/devops/k8s/nl-to-query-backend-deployment.yaml"
        ;;
    nl-to-query-frontend)
        REPO_PATH="${PROJECT_ROOT}/nl-to-query/frontend"
        DEPLOYMENT_FILE="${PROJECT_ROOT}/devops/k8s/nl-to-query-frontend-deployment.yaml"
        ;;
    payment-ledger)
        REPO_PATH="${PROJECT_ROOT}/payment-ledger"
        DEPLOYMENT_FILE="${PROJECT_ROOT}/devops/k8s/payment-ledger-deployment.yaml"
        ;;
    *)
        echo "❌ Unknown repository: ${REPOSITORY}"
        exit 1
        ;;
esac

# Checkout branch
echo "📥 Checking out branch ${BRANCH}..."
cd "${REPO_PATH}"
git fetch origin
git checkout "${BRANCH}"
git pull origin "${BRANCH}"
cd - > /dev/null

# Build Docker image
echo "🔨 Building Docker image..."
eval $(minikube -p minikube docker-env)
cd "${REPO_PATH}"
docker build -t "${REPOSITORY}:${BRANCH}" .
docker tag "${REPOSITORY}:${BRANCH}" "${REPOSITORY}:latest"
cd - > /dev/null

# Deploy to Kubernetes
echo "📦 Deploying to Kubernetes..."
sed "s|image: ${REPOSITORY}:.*|image: ${REPOSITORY}:${BRANCH}|g" "${DEPLOYMENT_FILE}" | kubectl apply -f -

# Wait for rollout
echo "⏳ Waiting for deployment..."
kubectl rollout status deployment/"${REPOSITORY}" --timeout=5m

echo "✅ Deployment complete!"
echo ""
echo "📊 Status:"
kubectl get pods -l app="${REPOSITORY}"
