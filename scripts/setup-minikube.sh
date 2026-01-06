#!/bin/bash

# Setup script for Minikube
# This script sets up minikube on your local machine

set -e

echo "🚀 Setting up Minikube for local Kubernetes deployment..."

# Check if minikube is installed
if ! command -v minikube &> /dev/null; then
    echo "❌ Minikube is not installed. Installing..."
    
    # Detect OS
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        echo "📦 Installing Minikube on macOS..."
        brew install minikube
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        # Linux
        echo "📦 Installing Minikube on Linux..."
        curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
        sudo install minikube-linux-amd64 /usr/local/bin/minikube
        rm minikube-linux-amd64
    else
        echo "❌ Unsupported OS. Please install Minikube manually."
        exit 1
    fi
else
    echo "✅ Minikube is already installed"
fi

# Check if kubectl is installed
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl is not installed. Installing..."
    
    if [[ "$OSTYPE" == "darwin"* ]]; then
        brew install kubectl
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
        sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
        rm kubectl
    fi
else
    echo "✅ kubectl is already installed"
fi

# Start minikube
echo "🔄 Starting Minikube cluster..."
minikube start --driver=docker --memory=4096 --cpus=2

# Enable addons
echo "🔧 Enabling Minikube addons..."
minikube addons enable ingress
minikube addons enable metrics-server

# Configure Docker to use minikube's Docker daemon
echo "🐳 Configuring Docker to use Minikube's Docker daemon..."
eval $(minikube -p minikube docker-env)

# Verify installation
echo "✅ Verifying installation..."
kubectl cluster-info
kubectl get nodes

echo ""
echo "🎉 Minikube setup complete!"
echo ""
echo "📝 Next steps:"
echo "   1. Make sure Docker Desktop is running (for DB, Redis, Kafka)"
echo "   2. Run: ./devops/scripts/setup-k8s-configs.sh to create Kubernetes configs"
echo "   3. Set up Jenkins (see devops/CI_CD_SETUP_GUIDE.md)"
echo ""
echo "💡 Useful commands:"
echo "   - minikube dashboard    # Open Kubernetes dashboard"
echo "   - minikube stop         # Stop minikube"
echo "   - minikube start        # Start minikube"
echo "   - kubectl get pods      # View running pods"
