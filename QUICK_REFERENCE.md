# Quick Reference Guide

## 🚀 Quick Start Commands

### Initial Setup (One-time)
```bash
# 1. Setup Minikube
./devops/scripts/setup-minikube.sh

# 2. Setup Kubernetes configs
./devops/scripts/setup-k8s-configs.sh

# 3. Setup Jenkins
./devops/scripts/setup-jenkins.sh
```

### Access Points
- **Jenkins UI**: http://localhost:8080
- **Minikube Dashboard**: `minikube dashboard` (opens in browser)
- **Frontend**: http://localhost:30080
- **Backend**: `kubectl port-forward svc/nl-to-query-backend 3000:3000` → http://localhost:3000
- **Payment Ledger**: `kubectl port-forward svc/payment-ledger 8050:8050` → http://localhost:8050

## 📋 Jenkins Deployment Steps

1. Open http://localhost:8080
2. Click "Deploy Services" job
3. Click "Build with Parameters"
4. Select:
   - **REPOSITORY**: Choose service (nl-to-query-backend, nl-to-query-frontend, payment-ledger)
   - **BRANCH**: Enter branch name (e.g., main, develop, feature/xyz)
5. Click "Build"
6. Watch the console output for progress

## 🔍 Common Commands

### Kubernetes
```bash
# View all pods
kubectl get pods

# View all services
kubectl get services

# View deployments
kubectl get deployments

# View logs
kubectl logs -l app=service-name

# Describe pod (debugging)
kubectl describe pod pod-name

# Delete deployment
kubectl delete deployment service-name

# Port forward to access service
kubectl port-forward svc/service-name local-port:service-port
```

### Minikube
```bash
# Start minikube
minikube start

# Stop minikube
minikube stop

# Status
minikube status

# Dashboard
minikube dashboard

# Use minikube's Docker
eval $(minikube -p minikube docker-env)
```

### Jenkins
```bash
# View Jenkins logs
docker logs -f jenkins-cicd

# Stop Jenkins
docker stop jenkins-cicd

# Start Jenkins
docker start jenkins-cicd

# Get admin password
docker exec jenkins-cicd cat /var/jenkins_home/secrets/initialAdminPassword
```

### Docker
```bash
# List images
docker images

# View running containers
docker ps

# Build image manually
docker build -t image-name:tag .
```

## 🐛 Troubleshooting Quick Fixes

### Pod won't start
```bash
# Check logs
kubectl logs -l app=service-name

# Check events
kubectl describe pod pod-name

# Check if image exists
docker images | grep service-name
```

### Can't connect to database/Redis/Kafka
- Verify Docker Desktop is running
- Check services: `docker ps`
- Verify ConfigMaps: `kubectl get configmap`
- Check secrets: `kubectl get secrets`

### Jenkins build fails
- Check console output in Jenkins UI
- Verify branch exists: `git branch -a`
- Check Docker is running: `docker ps`
- Verify minikube is running: `minikube status`

### Image not found
```bash
# Make sure you're using minikube's Docker
eval $(minikube -p minikube docker-env)

# Rebuild image
docker build -t service-name:tag .
```

## 📁 Project Structure

```
remote-journey/
├── nl-to-query/
│   ├── backend/          # Node.js backend
│   │   └── Dockerfile
│   └── frontend/         # React frontend
│       └── Dockerfile
├── payment-ledger/        # Java Spring Boot
│   └── Dockerfile
├── devops/                # DevOps configuration
│   ├── k8s/              # Kubernetes manifests
│   │   ├── *-deployment.yaml
│   │   ├── configmaps.yaml
│   │   └── secrets.yaml.example
│   ├── scripts/          # Setup scripts
│   │   ├── setup-minikube.sh
│   │   ├── setup-k8s-configs.sh
│   │   ├── setup-jenkins.sh
│   │   └── deploy-service.sh
│   ├── Jenkinsfile       # Jenkins pipeline
│   ├── CI_CD_SETUP_GUIDE.md  # Full documentation
│   └── QUICK_REFERENCE.md    # This file
```

## 🎯 Deployment Workflow

```
Developer → Git Push → Jenkins Detects → Build Image → Deploy to K8s → App Running
```

## 📊 Service Ports

| Service | Port | Access Method |
|---------|------|---------------|
| nl-to-query-frontend | 30080 | http://localhost:30080 |
| nl-to-query-backend | 3000 | Port-forward or via frontend |
| payment-ledger | 8050 | Port-forward |

## 🔐 Secrets Management

Secrets are stored in Kubernetes:
```bash
# View secrets
kubectl get secrets

# Edit secret (careful!)
kubectl edit secret secret-name

# Create new secret
kubectl create secret generic secret-name \
  --from-literal=key=value
```

## 🎓 Key Concepts

- **Pod**: A running container (your app instance)
- **Deployment**: Manages pods (ensures X copies running)
- **Service**: Provides stable access to pods
- **ConfigMap**: Configuration (non-sensitive)
- **Secret**: Sensitive data (passwords, keys)

## 📞 Need Help?

1. Check `devops/CI_CD_SETUP_GUIDE.md` for detailed explanations
2. Check Jenkins console output for errors
3. Check Kubernetes pod logs
4. Verify all services are running (Docker, Minikube, Jenkins)
