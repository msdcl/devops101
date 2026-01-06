# CI/CD Setup Guide - Simple Explanation

Welcome! This guide will help you set up a complete CI/CD (Continuous Integration/Continuous Deployment) pipeline for your 3 repositories. Don't worry if you're new to DevOps - we'll explain everything in simple terms!

## 📚 What is CI/CD? (Simple Explanation)

**CI/CD** stands for:
- **CI (Continuous Integration)**: Automatically build and test your code when you make changes
- **CD (Continuous Deployment)**: Automatically deploy your code to a server (in our case, Kubernetes)

Think of it like an assembly line:
1. You write code and push it to a branch
2. Jenkins (our automation tool) detects the change
3. Jenkins builds your code into a Docker image (like packaging an app)
4. Jenkins deploys it to Kubernetes (like installing the app on a server)
5. Your app is now running and accessible!

## 🏗️ What We're Building

You have 3 applications:
1. **nl-to-query-backend** - Node.js backend service
2. **nl-to-query-frontend** - React frontend application
3. **payment-ledger** - Java Spring Boot service

We'll set up:
- **Minikube**: A local Kubernetes cluster (like a mini cloud on your computer)
- **Jenkins**: An automation server that builds and deploys your code
- **Docker**: Packages your applications into containers
- **Kubernetes**: Runs and manages your applications

## 📋 Prerequisites

Before we start, make sure you have:
- ✅ Docker Desktop installed and running
- ✅ PostgreSQL, Redis, and Kafka running in Docker Desktop (you mentioned these are already set up)
- ✅ Git installed
- ✅ A terminal/command line access

## 🚀 Step-by-Step Setup

### Step 1: Install Minikube (Local Kubernetes)

Minikube lets you run Kubernetes on your local machine. Think of it as a mini version of a cloud platform.

```bash
# Run the setup script
./devops/scripts/setup-minikube.sh
```

**What this does:**
- Installs Minikube (if not already installed)
- Installs kubectl (Kubernetes command-line tool)
- Starts a local Kubernetes cluster
- Configures everything to work together

**Expected output:** You should see "🎉 Minikube setup complete!"

### Step 2: Create Kubernetes Configuration

Kubernetes needs to know:
- Where your database is (ConfigMap)
- What secrets to use (like API keys)

```bash
# Run the configuration script
./devops/scripts/setup-k8s-configs.sh
```

**What this does:**
- Creates ConfigMaps (configuration files for Kubernetes)
- Creates Secrets (secure storage for passwords and API keys)
- You'll be prompted to enter:
  - JWT Secret (for authentication)
  - OpenAI API Key (for the NL-to-Query service)
  - Database password

**Note:** Since your DB, Redis, and Kafka are running in Docker Desktop, we use `host.docker.internal` to connect from Kubernetes to Docker Desktop.

### Step 3: Install Jenkins

Jenkins is our automation server. It will:
- Watch for code changes
- Build your applications
- Deploy them to Kubernetes

```bash
# Run the Jenkins setup script
./devops/scripts/setup-jenkins.sh
```

**What this does:**
- Downloads and starts Jenkins in a Docker container
- Makes Jenkins accessible at http://localhost:8080
- Configures Jenkins to use Docker and Kubernetes

**After running:**
1. Wait about 30 seconds for Jenkins to start
2. Open http://localhost:8080 in your browser
3. You'll see a page asking for an "initial admin password"
4. Run this command to get the password:
   ```bash
   docker exec jenkins-cicd cat /var/jenkins_home/secrets/initialAdminPassword
   ```
5. Copy and paste the password into the Jenkins page
6. Click "Install suggested plugins" (this takes a few minutes)
7. Create an admin user (remember these credentials!)

### Step 4: Configure Jenkins for Kubernetes

Now we need to tell Jenkins how to talk to Kubernetes:

1. **Install Required Plugins:**
   - Go to "Manage Jenkins" → "Manage Plugins"
   - Click "Available" tab
   - Search for and install:
     - "Pipeline" (usually already installed)
     - "Docker Pipeline"
     - "Kubernetes CLI"
   - Click "Install without restart"
   - Restart Jenkins when prompted

2. **Configure Kubernetes Access:**
   - Go to "Manage Jenkins" → "Manage Nodes and Clouds" → "Configure Clouds"
   - We'll use Jenkins directly with minikube, so this step is optional
   - The Jenkinsfile we created handles minikube configuration automatically

3. **Create the Pipeline Job:**
   - Click "New Item" on the Jenkins dashboard
   - Enter name: "Deploy Services"
   - Select "Pipeline"
   - Click "OK"
   - Scroll down to "Pipeline" section
   - Under "Definition", select "Pipeline script from SCM"
   - SCM: Select "Git"
   - Repository URL: Enter the path to your local repository (or Git URL if using remote)
     - For local: `/Users/msc/Documents/remote-journey` (adjust to your path)
     - Or use: `file:///Users/msc/Documents/remote-journey`
   - Branch: `*/main` (or your default branch)
   - Script Path: `devops/Jenkinsfile`
   - Click "Save"

### Step 5: Configure Jenkins to Access Minikube

Jenkins needs to be able to run `kubectl` and `minikube` commands. Since we're running Jenkins in Docker, we need to make sure it can access these tools.

The setup script already configured this, but let's verify:

```bash
# Check if Jenkins can access kubectl
docker exec jenkins-cicd kubectl version --client

# Check if Jenkins can access minikube
docker exec jenkins-cicd minikube version
```

If these commands work, you're good! If not, we may need to adjust the Jenkins container configuration.

## 🎯 How to Use the Pipeline

### Using Jenkins UI (Recommended)

1. **Go to Jenkins Dashboard** (http://localhost:8080)
2. **Click on "Deploy Services"** job
3. **Click "Build with Parameters"** (on the left sidebar)
4. **Select:**
   - **REPOSITORY**: Choose which service to deploy
     - `nl-to-query-backend`
     - `nl-to-query-frontend`
     - `payment-ledger`
   - **BRANCH**: Enter the branch name (e.g., `main`, `develop`, `feature/new-feature`)
5. **Click "Build"**

Jenkins will now:
1. ✅ Checkout the code from the selected branch
2. ✅ Build a Docker image
3. ✅ Deploy to Kubernetes
4. ✅ Wait for the deployment to be ready
5. ✅ Run health checks

### What Happens Behind the Scenes

1. **Checkout**: Jenkins gets the code from your repository
2. **Build**: Jenkins runs `docker build` to create a container image
3. **Deploy**: Jenkins runs `kubectl apply` to deploy to Kubernetes
4. **Rollout**: Kubernetes gradually replaces old pods with new ones
5. **Health Check**: Jenkins verifies the deployment is working

### Viewing Deployment Status

After clicking "Build", you'll see:
- **Console Output**: Real-time logs of what Jenkins is doing
- **Build History**: List of all deployments
- **Build Status**: Green (success) or Red (failure)

### Accessing Your Applications

After deployment, your applications will be accessible at:

- **nl-to-query-frontend**: http://localhost:30080
  - (NodePort service, accessible from your machine)
  
- **nl-to-query-backend**: Access via frontend or port-forward:
  ```bash
  kubectl port-forward svc/nl-to-query-backend 3000:3000
  ```
  Then access at: http://localhost:3000

- **payment-ledger**: Port-forward:
  ```bash
  kubectl port-forward svc/payment-ledger 8050:8050
  ```
  Then access at: http://localhost:8050

## 🔧 Troubleshooting

### Problem: Jenkins can't find kubectl or minikube

**Solution:**
```bash
# Restart Jenkins with proper volume mounts
docker stop jenkins-cicd
docker rm jenkins-cicd
./devops/scripts/setup-jenkins.sh
```

### Problem: Deployment fails with "ImagePullBackOff"

**Solution:** This means Kubernetes can't find the Docker image. Make sure:
1. You're using minikube's Docker daemon:
   ```bash
   eval $(minikube -p minikube docker-env)
   ```
2. The image was built in minikube's Docker:
   ```bash
   docker images | grep your-service-name
   ```

### Problem: Can't connect to database/Redis/Kafka

**Solution:** Since these are running in Docker Desktop, we use `host.docker.internal` to connect. If this doesn't work:
1. Check Docker Desktop is running
2. Verify services are accessible:
   ```bash
   docker ps  # Should show PostgreSQL, Redis, Kafka
   ```
3. Update ConfigMaps if needed:
   ```bash
   kubectl edit configmap nl-to-query-config
   kubectl edit configmap payment-ledger-config
   ```

### Problem: Jenkins build fails

**Solution:**
1. Check the "Console Output" in Jenkins for error messages
2. Verify the branch name exists:
   ```bash
   cd your-repo-path
   git branch -a
   ```
3. Check if Docker is running:
   ```bash
   docker ps
   ```

### Problem: Pods are in "CrashLoopBackOff" state

**Solution:**
1. Check pod logs:
   ```bash
   kubectl logs -l app=your-service-name
   ```
2. Check pod events:
   ```bash
   kubectl describe pod your-pod-name
   ```
3. Common issues:
   - Missing environment variables (check ConfigMaps/Secrets)
   - Database connection issues
   - Application errors (check logs)

## 📊 Useful Commands

### Kubernetes Commands

```bash
# View all pods (running applications)
kubectl get pods

# View all services
kubectl get services

# View deployments
kubectl get deployments

# View logs from a pod
kubectl logs -l app=your-service-name

# Describe a pod (see details and events)
kubectl describe pod your-pod-name

# Delete a deployment
kubectl delete deployment your-service-name

# View minikube dashboard (web UI)
minikube dashboard
```

### Docker Commands

```bash
# List Docker images
docker images

# View running containers
docker ps

# View Jenkins logs
docker logs -f jenkins-cicd

# Stop Jenkins
docker stop jenkins-cicd

# Start Jenkins
docker start jenkins-cicd
```

### Minikube Commands

```bash
# Start minikube
minikube start

# Stop minikube
minikube stop

# View minikube status
minikube status

# Access minikube's Docker
eval $(minikube -p minikube docker-env)
```

## 🎓 Key Concepts Explained

### What is Kubernetes?

Kubernetes (K8s) is like a smart manager for your applications:
- **Pods**: The smallest unit - a running container (your app)
- **Deployments**: Manages pods - ensures X copies are always running
- **Services**: Provides a stable way to access pods (like a load balancer)
- **ConfigMaps**: Stores configuration (like environment variables)
- **Secrets**: Stores sensitive data (like passwords, API keys)

### What is Docker?

Docker packages your application and all its dependencies into a "container":
- Think of it like a shipping container - everything needed is inside
- Works the same way on any computer
- Isolated from other applications

### What is Jenkins?

Jenkins is an automation server:
- Watches for code changes
- Runs scripts automatically
- Builds and deploys your applications
- Provides a web UI to manage everything

### What is a Pipeline?

A pipeline is a series of steps that run automatically:
1. Checkout code
2. Build application
3. Run tests
4. Deploy to server
5. Verify deployment

## 🔄 Typical Workflow

Here's how you'd typically use this setup:

1. **Develop a feature:**
   ```bash
   git checkout -b feature/my-new-feature
   # Make changes to your code
   git commit -m "Add new feature"
   git push origin feature/my-new-feature
   ```

2. **Deploy via Jenkins:**
   - Go to Jenkins UI
   - Select repository: `nl-to-query-backend`
   - Enter branch: `feature/my-new-feature`
   - Click "Build"
   - Wait for deployment to complete

3. **Test your changes:**
   - Access the application
   - Verify it works as expected

4. **Merge to main:**
   ```bash
   git checkout main
   git merge feature/my-new-feature
   git push origin main
   ```

5. **Deploy main branch:**
   - Use Jenkins to deploy `main` branch
   - This is now your "production" version

## 🎉 Congratulations!

You now have a complete CI/CD pipeline! Here's what you've accomplished:

✅ Local Kubernetes cluster (Minikube)  
✅ Automated build and deployment (Jenkins)  
✅ Containerized applications (Docker)  
✅ Production-ready configuration  

## 📚 Next Steps

1. **Explore Jenkins:** Try deploying different branches
2. **Monitor Deployments:** Use `kubectl get pods` to see your apps running
3. **View Logs:** Use `kubectl logs` to debug issues
4. **Scale Applications:** Edit deployment YAML files to change replica count
5. **Add More Services:** Follow the same pattern for new applications

## 🆘 Need Help?

If you encounter issues:
1. Check the troubleshooting section above
2. Review Jenkins console output for errors
3. Check Kubernetes pod logs
4. Verify all services (Docker, Minikube, Jenkins) are running

Happy deploying! 🚀
