# CI/CD Pipeline Beginner's Guide

Welcome! This guide explains everything in simple terms. No DevOps experience required.

## Table of Contents
1. [What is CI/CD?](#what-is-cicd)
2. [Your Setup Overview](#your-setup-overview)
3. [Key Concepts Explained](#key-concepts-explained)
4. [Quick Start (5 minutes)](#quick-start)
5. [Step-by-Step Setup](#step-by-step-setup)
6. [Using Jenkins UI](#using-jenkins-ui)
7. [Common Commands](#common-commands)
8. [Troubleshooting](#troubleshooting)

---

## What is CI/CD?

### The Old Way (Manual Deployment)
```
1. You write code
2. You manually build it
3. You manually copy files to server
4. You manually restart the server
5. Pray it works 🙏
```

### The New Way (CI/CD)
```
1. You write code
2. Click a button in Jenkins
3. Everything happens automatically ✨
4. Your code is live!
```

**CI** = Continuous Integration = Automatically build & test your code
**CD** = Continuous Deployment = Automatically deploy your code

---

## Your Setup Overview

You have **3 repositories** (services):

| Service | What it does | Tech | Port |
|---------|--------------|------|------|
| `nl-to-query-backend` | API server | Node.js | 3000 |
| `nl-to-query-frontend` | Web UI | React | 80 |
| `payment-ledger` | Payment processing | Java | 8050 |

### The Big Picture

```
┌─────────────────────────────────────────────────────────────────────┐
│                         YOUR MAC                                     │
│                                                                      │
│   ┌─────────────────────────────────────────────────────────────┐   │
│   │                    DOCKER DESKTOP                            │   │
│   │                                                              │   │
│   │   Already Running:          Will Be Installed:               │   │
│   │   ┌──────────┐              ┌──────────────────────────┐    │   │
│   │   │PostgreSQL│              │        JENKINS           │    │   │
│   │   │  :5432   │              │  http://localhost:8080   │    │   │
│   │   └──────────┘              │                          │    │   │
│   │   ┌──────────┐              │  • Pick service          │    │   │
│   │   │  Redis   │              │  • Enter branch          │    │   │
│   │   │  :6379   │              │  • Click Build           │    │   │
│   │   └──────────┘              └──────────────────────────┘    │   │
│   │   ┌──────────┐                           │                  │   │
│   │   │  Kafka   │                           │ deploys to       │   │
│   │   │  :9092   │                           ▼                  │   │
│   │   └──────────┘              ┌──────────────────────────┐    │   │
│   │                             │       MINIKUBE           │    │   │
│   │                             │  (Mini Kubernetes)       │    │   │
│   │                             │                          │    │   │
│   │                             │  ┌────────────────────┐  │    │   │
│   │                             │  │ Your Services Run  │  │    │   │
│   │                             │  │ Here After Deploy  │  │    │   │
│   │                             │  └────────────────────┘  │    │   │
│   │                             └──────────────────────────┘    │   │
│   └─────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────┘
```

---

## Key Concepts Explained

### Docker 🐳
**What it is**: A way to package your app with everything it needs to run.

**Analogy**: Like shipping a package. Instead of just sending the item, you send the item + instructions + tools needed to use it.

```
Without Docker:
  "Here's my Node.js app"
  "But I don't have Node.js installed!"

With Docker:
  "Here's my app in a Docker container"
  "It runs perfectly because Node.js is included!"
```

### Kubernetes (K8s) ☸️
**What it is**: A system that manages your Docker containers.

**Analogy**: Like a manager at a restaurant. You tell them "I need 2 cooks" and they:
- Hire 2 cooks
- If one gets sick, hire a replacement
- If it's busy, hire more
- Makes sure everyone is working

```
You say: "Run 2 copies of my backend"
Kubernetes: "Done. And if one crashes, I'll restart it automatically."
```

### Minikube
**What it is**: Kubernetes for your laptop. The "mini" version.

### Jenkins 🔧
**What it is**: An automation server with a web UI.

**Analogy**: Like a robot assistant that follows instructions:
```
You: "Deploy the backend from branch 'feature/login'"
Jenkins:
  1. Gets the code from 'feature/login'
  2. Builds a Docker image
  3. Tells Kubernetes to run it
  4. Reports back: "Done!" or "There was a problem..."
```

### ConfigMaps & Secrets
**ConfigMaps**: Settings that aren't secret
```yaml
database_url: "postgresql://localhost:5432/mydb"
redis_host: "localhost"
```

**Secrets**: Sensitive settings (passwords, API keys)
```yaml
db_password: "super-secret-password"
openai_api_key: "sk-..."
```

---

## Quick Start

### One Command Setup
```bash
# From your project root
./devops/setup-all.sh
```

This installs everything and guides you through the process!

---

## Step-by-Step Setup

### Prerequisites
Make sure you have:
- [ ] Docker Desktop installed and running
- [ ] PostgreSQL running in Docker (port 5432)
- [ ] Redis running in Docker (port 6379)
- [ ] Kafka running in Docker (port 9092)

### Step 1: Run the Setup Script
```bash
cd /Users/msc/Documents/remote-journey
./devops/setup-all.sh
```

The script will:
1. Install Minikube (if not installed)
2. Install kubectl (if not installed)
3. Start Minikube cluster
4. Create Kubernetes configs
5. Install and start Jenkins

### Step 2: Get Jenkins Admin Password
After Jenkins starts, get the password:
```bash
docker exec jenkins-cicd cat /var/jenkins_home/secrets/initialAdminPassword
```

### Step 3: Setup Jenkins
1. Open http://localhost:8080
2. Enter the admin password
3. Click "Install suggested plugins" (wait ~5 minutes)
4. Create your admin user
5. Click "Save and Continue"
6. Click "Save and Finish"
7. Click "Start using Jenkins"

### Step 4: Create the Pipeline Job
1. Click "New Item" (top left)
2. Enter name: `deploy-service`
3. Select "Pipeline"
4. Click "OK"
5. Scroll to "Pipeline" section
6. Select "Pipeline script from SCM"
7. SCM: "Git"
8. Repository URL: `/workspace`
9. Branch Specifier: `*/main`
10. Script Path: `devops/Jenkinsfile`
11. Click "Save"

### Step 5: Your First Deployment!
1. Click "Build with Parameters"
2. Select "nl-to-query-frontend"
3. Branch: "main"
4. Click "Build"
5. Click on the build number to watch progress
6. Click "Console Output" to see logs

---

## Using Jenkins UI

### The Main Page
```
┌──────────────────────────────────────────────────────────────┐
│  Jenkins                                       [logout]       │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│  New Item    [deploy-service]                                │
│  People       └─ Last Success: #5                            │
│  Build History └─ Last Failure: N/A                          │
│  Manage Jenkins                                              │
│                                                              │
│  Build Queue                                                 │
│  (empty)                                                     │
│                                                              │
│  Build Executor Status                                       │
│  master - Idle                                               │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

### Building with Parameters
When you click "Build with Parameters":

```
┌──────────────────────────────────────────────────────────────┐
│  deploy-service > Build with Parameters                       │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│  REPOSITORY:  [nl-to-query-backend    ▼]                     │
│               ├─ nl-to-query-backend                         │
│               ├─ nl-to-query-frontend                        │
│               └─ payment-ledger                              │
│                                                              │
│  BRANCH:      [main_________________]                        │
│               (e.g., main, develop, feature/xyz)             │
│                                                              │
│                              [Build]                         │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

### Pipeline Stages
After clicking Build, you'll see:

```
┌──────────────────────────────────────────────────────────────┐
│  Build #1 > Pipeline                                          │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│  [Checkout] → [Build Image] → [Deploy] → [Rollout] → [Check] │
│     ✓             ✓            ✓           ⏳                │
│                                                              │
│  Stage View:                                                 │
│  ┌─────────┬─────────┬─────────┬─────────┬─────────┐        │
│  │Checkout │  Build  │ Deploy  │ Rollout │  Check  │        │
│  │  12s    │  45s    │   8s    │   ...   │   ...   │        │
│  └─────────┴─────────┴─────────┴─────────┴─────────┘        │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

---

## Common Commands

### Minikube Commands
```bash
# Start Minikube (if stopped)
minikube start

# Stop Minikube (to save resources)
minikube stop

# Open visual dashboard
minikube dashboard

# Check status
minikube status
```

### Kubernetes Commands
```bash
# See all running pods (services)
kubectl get pods

# See services and their ports
kubectl get services

# See detailed info about a pod
kubectl describe pod <pod-name>

# View logs of a service
kubectl logs -f -l app=nl-to-query-backend

# Access backend locally (port forwarding)
kubectl port-forward svc/nl-to-query-backend 3000:3000

# Access payment-ledger locally
kubectl port-forward svc/payment-ledger 8050:8050
```

### Jenkins Commands
```bash
# View Jenkins logs
docker logs -f jenkins-cicd

# Restart Jenkins
docker restart jenkins-cicd

# Stop Jenkins
docker stop jenkins-cicd

# Start Jenkins
docker start jenkins-cicd
```

### Quick Access URLs
| Service | URL |
|---------|-----|
| Jenkins | http://localhost:8080 |
| Frontend | http://localhost:30080 |
| Minikube Dashboard | Run `minikube dashboard` |

---

## Troubleshooting

### "Jenkins won't start"
```bash
# Check if port 8080 is in use
lsof -i :8080

# Check Jenkins container status
docker ps -a | grep jenkins

# View Jenkins logs
docker logs jenkins-cicd

# Try restarting
docker restart jenkins-cicd
```

### "Build fails at Docker stage"
```bash
# Make sure Docker is running
docker info

# Check if Minikube can access Docker
eval $(minikube docker-env)
docker ps
```

### "Deployment fails - pods not running"
```bash
# Check pod status
kubectl get pods

# If pods are "ImagePullBackOff" or "ErrImagePull"
# The image wasn't built correctly

# Check pod details
kubectl describe pod <pod-name>

# Check pod logs
kubectl logs <pod-name>
```

### "Can't connect to my service"
```bash
# Check if service exists
kubectl get services

# Check if pods are running
kubectl get pods

# Make sure you're using port-forward for backend/payment-ledger
kubectl port-forward svc/nl-to-query-backend 3000:3000
```

### "Database connection failed"
Make sure:
1. PostgreSQL is running in Docker Desktop
2. It's on port 5432
3. The database exists

```bash
# Check if PostgreSQL container is running
docker ps | grep postgres
```

### Reset Everything
If things are really broken:
```bash
# Stop everything
docker stop jenkins-cicd
minikube stop

# Delete everything
docker rm jenkins-cicd
minikube delete

# Start fresh
./devops/setup-all.sh
```

---

## What Happens During a Deployment?

Here's the flow when you click "Build" in Jenkins:

```
1. CHECKOUT
   └── Jenkins gets your code from the specified branch
   └── "git checkout feature/my-branch"

2. BUILD DOCKER IMAGE
   └── Reads the Dockerfile in your service folder
   └── Creates a container image with your app
   └── "docker build -t nl-to-query-backend:feature-my-branch ."

3. DEPLOY TO KUBERNETES
   └── Tells Kubernetes about your deployment
   └── Kubernetes pulls the new image
   └── "kubectl apply -f deployment.yaml"

4. WAIT FOR ROLLOUT
   └── Kubernetes starts new pods with new image
   └── Stops old pods gradually (zero downtime!)
   └── "kubectl rollout status deployment/..."

5. HEALTH CHECK
   └── Verifies pods are running
   └── Shows you the status
```

---

## Glossary

| Term | Simple Explanation |
|------|-------------------|
| **Pod** | A running instance of your service |
| **Deployment** | A "recipe" for creating pods |
| **Service** | A "phone number" to reach your pods |
| **Container** | Your app in a box with everything it needs |
| **Image** | A blueprint for creating containers |
| **Cluster** | A group of computers running Kubernetes |
| **Node** | One computer in the cluster |
| **Namespace** | A folder to organize things in Kubernetes |
| **ConfigMap** | Non-secret settings |
| **Secret** | Secret settings (passwords, keys) |
| **Pipeline** | A series of automated steps |
| **Stage** | One step in a pipeline |

---

## Next Steps

Once you're comfortable:

1. **Try different branches**: Deploy a feature branch instead of main
2. **Watch the dashboard**: Run `minikube dashboard` to see a visual interface
3. **Check logs**: Learn to debug using `kubectl logs`
4. **Scale up**: Try `kubectl scale deployment/nl-to-query-backend --replicas=3`

---

Need help? Check these resources:
- Minikube docs: https://minikube.sigs.k8s.io/docs/
- Kubernetes basics: https://kubernetes.io/docs/tutorials/kubernetes-basics/
- Jenkins docs: https://www.jenkins.io/doc/
