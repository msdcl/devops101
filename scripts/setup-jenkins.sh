#!/bin/bash

# ============================================================================
# Jenkins CI/CD Setup Script for Mac (Docker Desktop + Minikube)
# ============================================================================
# What this script does:
#   1. Creates a custom Jenkins image with Docker, kubectl, and minikube
#   2. Starts Jenkins with proper access to your local Minikube cluster
#   3. Provides you with the admin password to login
# ============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$( cd "${SCRIPT_DIR}/../.." && pwd )"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}   Jenkins CI/CD Setup for Minikube    ${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# -----------------------------------------------------------------------------
# Step 1: Check Prerequisites
# -----------------------------------------------------------------------------
echo -e "${YELLOW}Step 1: Checking prerequisites...${NC}"

# Check if Docker is running
if ! docker info &> /dev/null; then
    echo -e "${RED}Docker is not running. Please start Docker Desktop first.${NC}"
    exit 1
fi
echo -e "${GREEN}  Docker is running${NC}"

# Check if Minikube is installed
if ! command -v minikube &> /dev/null; then
    echo -e "${RED}Minikube is not installed. Run ./setup-minikube.sh first${NC}"
    exit 1
fi
echo -e "${GREEN}  Minikube is installed${NC}"

# Check if Minikube is running
if ! minikube status &> /dev/null; then
    echo -e "${YELLOW}  Starting Minikube...${NC}"
    minikube start --driver=docker
fi
echo -e "${GREEN}  Minikube is running${NC}"

# -----------------------------------------------------------------------------
# Step 2: Create Jenkins Dockerfile with all tools
# -----------------------------------------------------------------------------
echo ""
echo -e "${YELLOW}Step 2: Creating custom Jenkins image with DevOps tools...${NC}"

JENKINS_BUILD_DIR="${PROJECT_ROOT}/devops/jenkins-docker"
mkdir -p "${JENKINS_BUILD_DIR}"

# Create Dockerfile for Jenkins with Docker, kubectl, and minikube
cat > "${JENKINS_BUILD_DIR}/Dockerfile" << 'DOCKERFILE'
FROM jenkins/jenkins:lts

# Switch to root to install packages
USER root

# Install required tools
RUN apt-get update && apt-get install -y \
    apt-transport-https \
    ca-certificates \
    curl \
    gnupg \
    lsb-release \
    sudo \
    && rm -rf /var/lib/apt/lists/*

# Install Docker CLI
RUN curl -fsSL https://download.docker.com/linux/debian/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/debian $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null \
    && apt-get update \
    && apt-get install -y docker-ce-cli \
    && rm -rf /var/lib/apt/lists/*

# Install kubectl
RUN curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" \
    && install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl \
    && rm kubectl

# Install minikube
RUN curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64 \
    && install minikube-linux-amd64 /usr/local/bin/minikube \
    && rm minikube-linux-amd64

# Add jenkins user to docker group
RUN groupadd -f docker && usermod -aG docker jenkins

# Allow jenkins to run sudo without password (needed for some docker operations)
RUN echo "jenkins ALL=(ALL) NOPASSWD: ALL" >> /etc/sudoers

# Switch back to jenkins user
USER jenkins

# Skip initial setup wizard (we'll configure programmatically)
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=true"
DOCKERFILE

echo -e "${GREEN}  Dockerfile created${NC}"

# -----------------------------------------------------------------------------
# Step 3: Build custom Jenkins image
# -----------------------------------------------------------------------------
echo ""
echo -e "${YELLOW}Step 3: Building custom Jenkins image (this may take a few minutes)...${NC}"

docker build -t jenkins-cicd:local "${JENKINS_BUILD_DIR}" || {
    echo -e "${RED}Failed to build Jenkins image${NC}"
    exit 1
}
echo -e "${GREEN}  Jenkins image built successfully${NC}"

# -----------------------------------------------------------------------------
# Step 4: Stop existing Jenkins container if running
# -----------------------------------------------------------------------------
echo ""
echo -e "${YELLOW}Step 4: Cleaning up existing Jenkins container...${NC}"

if docker ps -a | grep -q jenkins-cicd; then
    docker stop jenkins-cicd 2>/dev/null || true
    docker rm jenkins-cicd 2>/dev/null || true
    echo -e "${GREEN}  Old container removed${NC}"
else
    echo -e "${GREEN}  No existing container found${NC}"
fi

# -----------------------------------------------------------------------------
# Step 5: Prepare volumes
# -----------------------------------------------------------------------------
echo ""
echo -e "${YELLOW}Step 5: Preparing Jenkins data directories...${NC}"

JENKINS_HOME="${HOME}/jenkins_home"
mkdir -p "${JENKINS_HOME}"
echo -e "${GREEN}  Jenkins home: ${JENKINS_HOME}${NC}"

# Copy kubeconfig for Jenkins to use
KUBE_CONFIG_DIR="${JENKINS_HOME}/.kube"
mkdir -p "${KUBE_CONFIG_DIR}"

# Get minikube's kubeconfig and copy it
minikube kubectl -- config view --flatten > "${KUBE_CONFIG_DIR}/config" 2>/dev/null || {
    cp "${HOME}/.kube/config" "${KUBE_CONFIG_DIR}/config" 2>/dev/null || true
}

# Update the kubeconfig to use host.docker.internal for the API server
if [[ -f "${KUBE_CONFIG_DIR}/config" ]]; then
    # Get minikube IP and replace with host.docker.internal
    MINIKUBE_IP=$(minikube ip 2>/dev/null || echo "127.0.0.1")
    sed -i.bak "s|https://${MINIKUBE_IP}:|https://host.docker.internal:|g" "${KUBE_CONFIG_DIR}/config" 2>/dev/null || true
    # Also handle 127.0.0.1 case
    sed -i.bak "s|https://127.0.0.1:|https://host.docker.internal:|g" "${KUBE_CONFIG_DIR}/config" 2>/dev/null || true
    rm -f "${KUBE_CONFIG_DIR}/config.bak" 2>/dev/null || true
fi

echo -e "${GREEN}  Kubeconfig prepared${NC}"

# -----------------------------------------------------------------------------
# Step 6: Start Jenkins container
# -----------------------------------------------------------------------------
echo ""
echo -e "${YELLOW}Step 6: Starting Jenkins container...${NC}"

# Get minikube certificate directory
MINIKUBE_HOME="${HOME}/.minikube"

# Use port 8081 if 8080 is busy
JENKINS_PORT=8080
if lsof -i :8080 &>/dev/null; then
    echo -e "${YELLOW}  Port 8080 is in use, using 8081 instead${NC}"
    JENKINS_PORT=8081
fi

docker run -d \
    --name jenkins-cicd \
    --restart=unless-stopped \
    -p ${JENKINS_PORT}:8080 \
    -p 50000:50000 \
    -v "${JENKINS_HOME}:/var/jenkins_home" \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "${PROJECT_ROOT}:/workspace" \
    -v "${MINIKUBE_HOME}/profiles/minikube:/var/jenkins_home/.minikube/profiles/minikube:ro" \
    -v "${MINIKUBE_HOME}/ca.crt:/var/jenkins_home/.minikube/ca.crt:ro" \
    -v "${MINIKUBE_HOME}/profiles/minikube/client.crt:/var/jenkins_home/.minikube/profiles/minikube/client.crt:ro" \
    -v "${MINIKUBE_HOME}/profiles/minikube/client.key:/var/jenkins_home/.minikube/profiles/minikube/client.key:ro" \
    -e KUBECONFIG=/var/jenkins_home/.kube/config \
    --add-host=host.docker.internal:host-gateway \
    jenkins-cicd:local

echo -e "${GREEN}  Jenkins container started${NC}"

# -----------------------------------------------------------------------------
# Step 7: Wait for Jenkins to start and get password
# -----------------------------------------------------------------------------
echo ""
echo -e "${YELLOW}Step 7: Waiting for Jenkins to initialize (30-60 seconds)...${NC}"

# Wait for Jenkins to fully start
MAX_WAIT=120
WAIT_TIME=0
while [ $WAIT_TIME -lt $MAX_WAIT ]; do
    if docker exec jenkins-cicd test -f /var/jenkins_home/secrets/initialAdminPassword 2>/dev/null; then
        break
    fi
    sleep 5
    WAIT_TIME=$((WAIT_TIME + 5))
    echo -e "  Waiting... (${WAIT_TIME}s)"
done

# Get the admin password
ADMIN_PASSWORD=""
if docker exec jenkins-cicd test -f /var/jenkins_home/secrets/initialAdminPassword 2>/dev/null; then
    ADMIN_PASSWORD=$(docker exec jenkins-cicd cat /var/jenkins_home/secrets/initialAdminPassword 2>/dev/null)
fi

# -----------------------------------------------------------------------------
# Output Results
# -----------------------------------------------------------------------------
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   Jenkins Setup Complete!             ${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${BLUE}Jenkins URL:${NC} http://localhost:${JENKINS_PORT}"
echo ""
if [ -n "$ADMIN_PASSWORD" ]; then
    echo -e "${BLUE}Initial Admin Password:${NC}"
    echo -e "${YELLOW}${ADMIN_PASSWORD}${NC}"
else
    echo -e "${YELLOW}Admin password not ready yet. Get it with:${NC}"
    echo "  docker exec jenkins-cicd cat /var/jenkins_home/secrets/initialAdminPassword"
fi
echo ""
echo -e "${BLUE}Next Steps:${NC}"
echo "  1. Open http://localhost:8080 in your browser"
echo "  2. Enter the admin password shown above"
echo "  3. Click 'Install suggested plugins'"
echo "  4. Create your admin user"
echo "  5. Create a Pipeline job (see below)"
echo ""
echo -e "${BLUE}To create the deployment pipeline:${NC}"
echo "  1. Click 'New Item' in Jenkins"
echo "  2. Enter name: 'deploy-service'"
echo "  3. Select 'Pipeline' and click OK"
echo "  4. Scroll to 'Pipeline' section"
echo "  5. Select 'Pipeline script from SCM'"
echo "  6. SCM: Git"
echo "  7. Repository URL: /workspace"
echo "  8. Script Path: devops/Jenkinsfile"
echo "  9. Click Save"
echo ""
echo -e "${BLUE}Useful Commands:${NC}"
echo "  docker logs -f jenkins-cicd     # View Jenkins logs"
echo "  docker stop jenkins-cicd        # Stop Jenkins"
echo "  docker start jenkins-cicd       # Start Jenkins"
echo "  docker restart jenkins-cicd     # Restart Jenkins"
echo ""
