#!/bin/bash

# ============================================================================
# COMPLETE CI/CD SETUP SCRIPT
# ============================================================================
# This is your ONE-COMMAND setup for the entire CI/CD pipeline!
#
# What this script does:
#   Step 1: Installs Minikube (local Kubernetes)
#   Step 2: Sets up Kubernetes configs (ConfigMaps & Secrets)
#   Step 3: Installs Jenkins (CI/CD tool)
#   Step 4: Provides next steps
#
# Prerequisites:
#   - Docker Desktop installed and running
#   - Homebrew installed (for Mac)
#   - PostgreSQL, Redis, Kafka running in Docker Desktop
#
# Usage:
#   chmod +x devops/setup-all.sh
#   ./devops/setup-all.sh
# ============================================================================

set -e

# Colors for pretty output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$( cd "${SCRIPT_DIR}/.." && pwd )"

# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

print_header() {
    echo ""
    echo -e "${PURPLE}============================================================${NC}"
    echo -e "${PURPLE}  $1${NC}"
    echo -e "${PURPLE}============================================================${NC}"
    echo ""
}

print_step() {
    echo -e "${CYAN}>>> $1${NC}"
}

print_success() {
    echo -e "${GREEN}$1${NC}"
}

print_warning() {
    echo -e "${YELLOW}$1${NC}"
}

print_error() {
    echo -e "${RED}$1${NC}"
}

# ============================================================================
# WELCOME MESSAGE
# ============================================================================

clear
echo -e "${BLUE}"
echo "  ____  ___    ____ ____    ____       _               "
echo " / ___|/ _ \  / ___|  _ \  / ___|  ___| |_ _   _ _ __  "
echo "| |   | | | || |   | | | | \___ \ / _ \ __| | | | '_ \ "
echo "| |___| |_| || |___| |_| |  ___) |  __/ |_| |_| | |_) |"
echo " \____|\___/  \____|____/  |____/ \___|\__|\__,_| .__/ "
echo "                                                |_|    "
echo -e "${NC}"
echo -e "${YELLOW}Setting up CI/CD for your 3 repositories:${NC}"
echo "  1. nl-to-query/backend  (Node.js)"
echo "  2. nl-to-query/frontend (React)"
echo "  3. payment-ledger       (Java Spring Boot)"
echo ""
echo -e "${YELLOW}This will install:${NC}"
echo "  - Minikube (Local Kubernetes cluster)"
echo "  - kubectl (Kubernetes CLI)"
echo "  - Jenkins (CI/CD automation server)"
echo ""

read -p "Press Enter to continue or Ctrl+C to cancel..."

# ============================================================================
# STEP 0: CHECK PREREQUISITES
# ============================================================================

print_header "STEP 0: Checking Prerequisites"

# Check Docker
print_step "Checking Docker Desktop..."
if ! docker info &> /dev/null; then
    print_error "Docker is not running!"
    print_error "Please start Docker Desktop and run this script again."
    exit 1
fi
print_success "  Docker is running"

# Check Homebrew (Mac)
if [[ "$OSTYPE" == "darwin"* ]]; then
    print_step "Checking Homebrew..."
    if ! command -v brew &> /dev/null; then
        print_warning "  Homebrew not found. Installing..."
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi
    print_success "  Homebrew is available"
fi

# Check if databases are running
print_step "Checking if your databases are accessible..."
if docker ps | grep -q postgres; then
    print_success "  PostgreSQL container found"
else
    print_warning "  PostgreSQL container not found in Docker"
    print_warning "  Make sure PostgreSQL is running before deploying services"
fi

# ============================================================================
# STEP 1: INSTALL MINIKUBE
# ============================================================================

print_header "STEP 1: Setting Up Minikube (Local Kubernetes)"

echo -e "${YELLOW}What is Minikube?${NC}"
echo "Minikube runs a Kubernetes cluster on your laptop."
echo "Think of it as a 'mini server farm' for testing your apps."
echo ""

# Install minikube if needed
print_step "Checking Minikube installation..."
if ! command -v minikube &> /dev/null; then
    print_warning "  Minikube not found. Installing..."
    if [[ "$OSTYPE" == "darwin"* ]]; then
        brew install minikube
    else
        curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
        sudo install minikube-linux-amd64 /usr/local/bin/minikube
        rm minikube-linux-amd64
    fi
fi
print_success "  Minikube is installed"

# Install kubectl if needed
print_step "Checking kubectl installation..."
if ! command -v kubectl &> /dev/null; then
    print_warning "  kubectl not found. Installing..."
    if [[ "$OSTYPE" == "darwin"* ]]; then
        brew install kubectl
    else
        curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
        sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
        rm kubectl
    fi
fi
print_success "  kubectl is installed"

# Start Minikube
print_step "Starting Minikube cluster..."
if minikube status &> /dev/null; then
    print_success "  Minikube is already running"
else
    minikube start --driver=docker --memory=4096 --cpus=2
    print_success "  Minikube started successfully"
fi

# Enable useful addons
print_step "Enabling Minikube addons..."
minikube addons enable ingress 2>/dev/null || true
minikube addons enable metrics-server 2>/dev/null || true
print_success "  Addons enabled"

# Verify cluster
print_step "Verifying cluster is working..."
kubectl cluster-info
echo ""
print_success "Minikube is ready!"

# ============================================================================
# STEP 2: CONFIGURE KUBERNETES
# ============================================================================

print_header "STEP 2: Setting Up Kubernetes Configuration"

echo -e "${YELLOW}What are ConfigMaps and Secrets?${NC}"
echo "ConfigMaps: Store settings like database URLs, API endpoints"
echo "Secrets: Store sensitive data like passwords, API keys"
echo ""

# Apply ConfigMaps
print_step "Creating ConfigMaps..."
kubectl apply -f "${PROJECT_ROOT}/devops/k8s/configmaps.yaml"
print_success "  ConfigMaps created"

# Create Secrets
print_step "Creating Secrets..."
echo ""
echo "I'll ask for some secret values. Press Enter to use defaults."
echo ""

# JWT Secret
read -sp "Enter JWT Secret (press Enter for default): " JWT_SECRET
JWT_SECRET=${JWT_SECRET:-"local-dev-jwt-secret-change-in-prod"}
echo ""

# OpenAI API Key
read -sp "Enter OpenAI API Key (press Enter to skip): " OPENAI_KEY
OPENAI_KEY=${OPENAI_KEY:-"sk-placeholder"}
echo ""

# DB Password
read -sp "Enter PostgreSQL password (press Enter for 'postgres'): " DB_PASSWORD
DB_PASSWORD=${DB_PASSWORD:-"postgres"}
echo ""
echo ""

# Create the secrets
kubectl create secret generic nl-to-query-secrets \
    --from-literal=jwt_secret="${JWT_SECRET}" \
    --from-literal=openai_api_key="${OPENAI_KEY}" \
    --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret generic payment-ledger-secrets \
    --from-literal=db_password="${DB_PASSWORD}" \
    --dry-run=client -o yaml | kubectl apply -f -

print_success "  Secrets created"

# Verify
print_step "Verifying Kubernetes configuration..."
echo ""
echo "ConfigMaps:"
kubectl get configmaps | grep -E "nl-to-query|payment-ledger" || echo "  (none yet)"
echo ""
echo "Secrets:"
kubectl get secrets | grep -E "nl-to-query|payment-ledger" || echo "  (none yet)"
echo ""
print_success "Kubernetes configuration complete!"

# ============================================================================
# STEP 3: SETUP JENKINS
# ============================================================================

print_header "STEP 3: Setting Up Jenkins (CI/CD Server)"

echo -e "${YELLOW}What is Jenkins?${NC}"
echo "Jenkins is your deployment manager. It has a web UI where you:"
echo "  1. Pick which service to deploy (dropdown)"
echo "  2. Enter the branch name"
echo "  3. Click 'Build' - Jenkins does the rest!"
echo ""

read -p "Press Enter to install Jenkins..."

# Run the Jenkins setup script
bash "${SCRIPT_DIR}/scripts/setup-jenkins.sh"

# ============================================================================
# FINAL SUMMARY
# ============================================================================

print_header "SETUP COMPLETE!"

echo -e "${GREEN}Your CI/CD pipeline is ready!${NC}"
echo ""
echo -e "${YELLOW}What was installed:${NC}"
echo "  Minikube    : Local Kubernetes cluster"
echo "  kubectl     : Kubernetes command-line tool"
echo "  Jenkins     : CI/CD automation server"
echo ""
echo -e "${YELLOW}Quick Reference:${NC}"
echo ""
echo "  Jenkins UI      : http://localhost:8080"
echo "  Minikube Dashboard: minikube dashboard"
echo ""
echo -e "${YELLOW}To deploy a service:${NC}"
echo "  1. Open http://localhost:8080"
echo "  2. Click on 'deploy-service' job"
echo "  3. Click 'Build with Parameters'"
echo "  4. Select repository and enter branch"
echo "  5. Click 'Build'"
echo ""
echo -e "${YELLOW}Access your deployed services:${NC}"
echo "  Frontend        : http://localhost:30080"
echo "  Backend (API)   : kubectl port-forward svc/nl-to-query-backend 3000:3000"
echo "  Payment Ledger  : kubectl port-forward svc/payment-ledger 8050:8050"
echo ""
echo -e "${YELLOW}Useful commands:${NC}"
echo "  kubectl get pods              # See running services"
echo "  kubectl get services          # See service endpoints"
echo "  kubectl logs -f <pod-name>    # View logs"
echo "  minikube dashboard            # Visual dashboard"
echo ""
echo -e "${GREEN}Happy deploying!${NC}"
echo ""
