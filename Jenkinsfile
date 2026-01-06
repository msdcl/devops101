// ============================================================================
// Jenkins Pipeline for Deploying Services to Minikube
// ============================================================================
// This pipeline lets you:
//   1. Select which service to deploy (dropdown)
//   2. Enter the branch name you want to deploy
//   3. Build and deploy that branch to your local Kubernetes cluster
// ============================================================================

pipeline {
    agent any

    // -------------------------------------------------------------------------
    // PARAMETERS - These create the UI form in Jenkins
    // -------------------------------------------------------------------------
    // When you run this job, Jenkins shows a form with these fields:
    //   - REPOSITORY: Dropdown to pick which service
    //   - BRANCH: Text field to enter branch name
    // -------------------------------------------------------------------------
    parameters {
        choice(
            name: 'REPOSITORY',
            choices: [
                'nl-to-query-backend',
                'nl-to-query-frontend',
                'payment-ledger'
            ],
            description: 'Select which repository/service to deploy'
        )
        string(
            name: 'BRANCH',
            defaultValue: 'main',
            description: 'Branch name to deploy (e.g., main, develop, feature/xyz)'
        )
    }

    // -------------------------------------------------------------------------
    // ENVIRONMENT VARIABLES - Settings used throughout the pipeline
    // -------------------------------------------------------------------------
    environment {
        // Workspace where your project files are mounted
        PROJECT_ROOT = '/workspace'
        // Kubernetes namespace (like a folder in K8s)
        K8S_NAMESPACE = 'default'
    }

    // -------------------------------------------------------------------------
    // STAGES - The steps Jenkins will execute
    // -------------------------------------------------------------------------
    stages {

        // ---------------------------------------------------------------------
        // Stage 1: CHECKOUT
        // What it does: Gets the specific branch of code you want to deploy
        // ---------------------------------------------------------------------
        stage('Checkout') {
            steps {
                script {
                    echo "=========================================="
                    echo "STAGE 1: CHECKOUT"
                    echo "=========================================="
                    echo "Deploying: ${params.REPOSITORY}"
                    echo "Branch: ${params.BRANCH}"
                    echo ""

                    // Map the repository name to its folder path
                    def repoPath = ""
                    switch(params.REPOSITORY) {
                        case 'nl-to-query-backend':
                            repoPath = "${PROJECT_ROOT}/nl-to-query/backend"
                            break
                        case 'nl-to-query-frontend':
                            repoPath = "${PROJECT_ROOT}/nl-to-query/frontend"
                            break
                        case 'payment-ledger':
                            repoPath = "${PROJECT_ROOT}/payment-ledger"
                            break
                    }

                    // Checkout the specified branch
                    dir(repoPath) {
                        sh """
                            echo "Fetching latest code..."
                            git fetch origin || echo "Note: fetch failed, using local code"

                            echo "Checking out branch: ${params.BRANCH}"
                            git checkout ${params.BRANCH} || git checkout -b ${params.BRANCH}

                            git pull origin ${params.BRANCH} || echo "Note: pull failed, using local code"

                            echo ""
                            echo "Current commit:"
                            git log -1 --oneline || true
                            echo ""
                        """
                    }

                    echo "Checkout complete!"
                }
            }
        }

        // ---------------------------------------------------------------------
        // Stage 2: BUILD DOCKER IMAGE
        // What it does: Packages your code into a Docker container
        // Think of it as: Creating a shipping box with your app inside
        // ---------------------------------------------------------------------
        stage('Build Docker Image') {
            steps {
                script {
                    echo "=========================================="
                    echo "STAGE 2: BUILD DOCKER IMAGE"
                    echo "=========================================="

                    def repoPath = ""
                    def imageName = params.REPOSITORY.toLowerCase()

                    switch(params.REPOSITORY) {
                        case 'nl-to-query-backend':
                            repoPath = "${PROJECT_ROOT}/nl-to-query/backend"
                            break
                        case 'nl-to-query-frontend':
                            repoPath = "${PROJECT_ROOT}/nl-to-query/frontend"
                            break
                        case 'payment-ledger':
                            repoPath = "${PROJECT_ROOT}/payment-ledger"
                            break
                    }

                    // Sanitize branch name for Docker tag (replace / with -)
                    def imageTag = params.BRANCH.replaceAll('/', '-').toLowerCase()

                    dir(repoPath) {
                        sh """
                            echo "Building Docker image..."
                            echo "Image name: ${imageName}:${imageTag}"
                            echo ""

                            # Build the Docker image
                            # The Dockerfile in each repo tells Docker how to package the app
                            docker build -t ${imageName}:${imageTag} .

                            # Also tag as 'latest' for convenience
                            docker tag ${imageName}:${imageTag} ${imageName}:latest

                            echo ""
                            echo "Image built successfully!"
                            echo "Tagged as: ${imageName}:${imageTag}"
                            echo "Tagged as: ${imageName}:latest"
                        """
                    }
                }
            }
        }

        // ---------------------------------------------------------------------
        // Stage 3: DEPLOY TO KUBERNETES
        // What it does: Tells Kubernetes to run your new Docker image
        // Think of it as: Telling the server "run this new version"
        // ---------------------------------------------------------------------
        stage('Deploy to Kubernetes') {
            steps {
                script {
                    echo "=========================================="
                    echo "STAGE 3: DEPLOY TO KUBERNETES"
                    echo "=========================================="

                    def imageName = params.REPOSITORY.toLowerCase()
                    def imageTag = params.BRANCH.replaceAll('/', '-').toLowerCase()
                    def deploymentFile = ""

                    // Find the right deployment file
                    switch(params.REPOSITORY) {
                        case 'nl-to-query-backend':
                            deploymentFile = "${PROJECT_ROOT}/devops/k8s/nl-to-query-backend-deployment.yaml"
                            break
                        case 'nl-to-query-frontend':
                            deploymentFile = "${PROJECT_ROOT}/devops/k8s/nl-to-query-frontend-deployment.yaml"
                            break
                        case 'payment-ledger':
                            deploymentFile = "${PROJECT_ROOT}/devops/k8s/payment-ledger-deployment.yaml"
                            break
                    }

                    sh """
                        echo "Deploying to Kubernetes..."
                        echo "Using deployment file: ${deploymentFile}"
                        echo ""

                        # First, make sure ConfigMaps and Secrets exist
                        kubectl apply -f ${PROJECT_ROOT}/devops/k8s/configmaps.yaml || true

                        # Apply the deployment
                        # This tells Kubernetes: "Make sure this service is running"
                        kubectl apply -f ${deploymentFile}

                        # Update the deployment to use our new image
                        # This triggers a rolling update (zero-downtime deployment)
                        kubectl set image deployment/${imageName} \
                            backend=${imageName}:${imageTag} \
                            frontend=${imageName}:${imageTag} \
                            payment-ledger=${imageName}:${imageTag} \
                            --record 2>/dev/null || true

                        echo ""
                        echo "Deployment applied!"
                    """
                }
            }
        }

        // ---------------------------------------------------------------------
        // Stage 4: WAIT FOR ROLLOUT
        // What it does: Waits until the new version is fully running
        // ---------------------------------------------------------------------
        stage('Wait for Rollout') {
            steps {
                script {
                    echo "=========================================="
                    echo "STAGE 4: WAIT FOR ROLLOUT"
                    echo "=========================================="

                    def deploymentName = params.REPOSITORY.toLowerCase()

                    sh """
                        echo "Waiting for deployment to be ready..."
                        echo "This may take 1-2 minutes..."
                        echo ""

                        # Wait for Kubernetes to finish deploying
                        # --timeout=5m means give up after 5 minutes
                        kubectl rollout status deployment/${deploymentName} --timeout=5m

                        echo ""
                        echo "Rollout complete!"
                    """
                }
            }
        }

        // ---------------------------------------------------------------------
        // Stage 5: HEALTH CHECK
        // What it does: Verifies the deployed service is working
        // ---------------------------------------------------------------------
        stage('Health Check') {
            steps {
                script {
                    echo "=========================================="
                    echo "STAGE 5: HEALTH CHECK"
                    echo "=========================================="

                    def serviceName = params.REPOSITORY.toLowerCase()

                    sh """
                        echo "Checking deployment status..."
                        echo ""

                        # Show the pods (instances of your app)
                        echo "Running Pods:"
                        kubectl get pods -l app=${serviceName} -o wide

                        echo ""
                        echo "Deployment Details:"
                        kubectl get deployment ${serviceName}

                        echo ""
                        echo "Service Details:"
                        kubectl get service ${serviceName}
                    """
                }
            }
        }
    }

    // -------------------------------------------------------------------------
    // POST ACTIONS - What happens after all stages complete
    // -------------------------------------------------------------------------
    post {
        success {
            script {
                def serviceName = params.REPOSITORY.toLowerCase()
                def accessInfo = ""

                switch(params.REPOSITORY) {
                    case 'nl-to-query-frontend':
                        accessInfo = "Access at: http://localhost:30080"
                        break
                    case 'nl-to-query-backend':
                        accessInfo = "Port-forward: kubectl port-forward svc/nl-to-query-backend 3000:3000"
                        break
                    case 'payment-ledger':
                        accessInfo = "Port-forward: kubectl port-forward svc/payment-ledger 8050:8050"
                        break
                }

                echo """
========================================
    DEPLOYMENT SUCCESSFUL!
========================================
Service: ${params.REPOSITORY}
Branch: ${params.BRANCH}
Status: Running

${accessInfo}

View logs: kubectl logs -l app=${serviceName} -f
========================================
"""
            }
        }
        failure {
            script {
                def serviceName = params.REPOSITORY.toLowerCase()
                echo """
========================================
    DEPLOYMENT FAILED!
========================================
Service: ${params.REPOSITORY}
Branch: ${params.BRANCH}

Troubleshooting:
1. Check pod status: kubectl get pods -l app=${serviceName}
2. View pod logs: kubectl logs -l app=${serviceName}
3. Describe pod: kubectl describe pod -l app=${serviceName}
========================================
"""
                sh """
                    echo "Recent events:"
                    kubectl get events --sort-by='.lastTimestamp' | tail -20
                """
            }
        }
    }
}
