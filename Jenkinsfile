pipeline {
    agent any

    stages {

        stage('Checkout Code') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/franklyniyala/ecommerce_app.git'
            }
        }

        stage('Sonarqube Analysis') {
            steps {
                withCredentials([string(
                    credentialsId: 'SONAR_TOKEN',
                    variable: 'SONAR_TOKEN'
                )]) {
                    sh '''
                    docker run --rm \
                    -e SONAR_TOKEN=$SONAR_TOKEN \
                    -v $(pwd):/usr/src \
                    sonarsource/sonar-scanner-cli \
                    -Dsonar.projectKey=frank-org_ecommerce-app \
                    -Dsonar.organization=frank-org \
                    -Dsonar.sources=. \
                    -Dsonar.host.url=https://sonarcloud.io \
                    '''
                }
            }
        }

        stage('Test AWS ECR Authentication') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'AWS_ECR_CREDENTIALS',
                    usernameVariable: 'AWS_ACCESS_KEY_ID',
                    passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                )]) {
                    withEnv([
                        'AWS_DEFAULT_REGION=us-east-1',
                        'AWS_REGION=us-east-1',
                        'ECR_REGISTRY=183295425286.dkr.ecr.us-east-1.amazonaws.com'
                    ]) {
                        sh '''
                            echo "Checking AWS identity..."
                            aws sts get-caller-identity

                            echo "Authenticating Docker with ECR..."
                            aws ecr get-login-password --region "$AWS_REGION" |
                            docker login --username AWS --password-stdin "$ECR_REGISTRY"
                        '''
                    }
                }
            }
        }

        stage('Build Frontend Production Image') {
            steps {
                sh '''
                docker build \
                -f frontend/Dockerfile.prod \
                -t ecommerce-frontend:v1 \
                ./frontend
                '''
            }
        }

        stage('Build Backend Production Image') {
            steps {
                sh '''
                docker build \
                -f backend/Dockerfile.prod \
                -t ecommerce-backend:v1 \
                ./backend
                '''
            }
        }

                stage('Push Images to AWS ECR') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'AWS_ECR_CREDENTIALS',
                    usernameVariable: 'AWS_ACCESS_KEY_ID',
                    passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                )]) {
                    withEnv([
                        'AWS_DEFAULT_REGION=us-east-1',
                        'AWS_REGION=us-east-1',
                        'ECR_REGISTRY=183295425286.dkr.ecr.us-east-1.amazonaws.com'
                    ]) {
                        sh '''
                            set -e
                            set -o pipefail

                            echo "Tagging frontend image..."
                            docker tag ecommerce-frontend:v1 \
                            "$ECR_REGISTRY/ecommerce-frontend:v1"

                            echo "Tagging backend image..."
                            docker tag ecommerce-backend:v1 \
                            "$ECR_REGISTRY/ecommerce-backend:v1"

                            echo "Authenticating with AWS ECR..."
                            aws ecr get-login-password --region "$AWS_REGION" |
                            docker login --username AWS --password-stdin "$ECR_REGISTRY"

                            echo "Pushing frontend image..."
                            docker push "$ECR_REGISTRY/ecommerce-frontend:v1"

                            echo "Pushing backend image..."
                            docker push "$ECR_REGISTRY/ecommerce-backend:v1"
                        '''
                    }
                }
            }
        }

        stage('Deploy to AWS EKS') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'AWS_ECR_CREDENTIALS',
                    usernameVariable: 'AWS_ACCESS_KEY_ID',
                    passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                ),
                usernamePassword(
                    credentialsId: 'mongo-db',
                    usernameVariable: 'MONGO_USERNAME',
                    passwordVariable: 'MONGO_PASSWORD'
                )
                ]) {
                    withEnv([
                        'AWS_DEFAULT_REGION=us-east-1',
                        'AWS_REGION=us-east-1',
                        'EKS_CLUSTER=ecommerce-eks-cluster',
                        'ECR_REGISTRY=183295425286.dkr.ecr.us-east-1.amazonaws.com'
                    ]) {
                        sh '''
                            #!/bin/bash
                            set -euo pipefail
                            set +x

                            echo "Configuring Kubernetes access..."

                            export KUBECONFIG="$WORKSPACE/.kube/config"
                            mkdir -p "$(dirname "$KUBECONFIG")"

                            aws eks update-kubeconfig \
                                --region "$AWS_REGION" \
                                --name "$EKS_CLUSTER"

                            echo "Creating MongoDB connection string..."

                            MONGODB_URI=$(python3 -c '

from urllib.parse import quote

username = quote(os.environ["MONGO_USERNAME"], safe="")
password = quote(os.environ["MONGO_PASSWORD"], safe="")

print(
    f"mongodb://{username}:{password}"
    "@database:27017/ecommerce?authSource=admin"
)
')

                            echo "Creating or updating MongoDB Kubernetes Secret..."

                            kubectl create secret generic mongodb-secret \
                                --namespace ecommerce \
                                --from-literal=username="$MONGO_USERNAME" \
                                --from-literal=password="$MONGO_PASSWORD" \
                                --from-literal=database=ecommerce \
                                --from-literal=mongodb-uri="$MONGODB_URI" \
                                --dry-run=client -o yaml |
                            kubectl apply -f -

                            echo "Deploying MongoDB storage..."

                            kubectl apply -f K8s/mongodb-pvc.yaml
                            kubectl apply -f K8s/mongodb-service.yaml
                            kubectl apply -f K8s/mongodb-deployment.yaml

                            echo "Deploying backend..."

                            kubectl apply -f K8s/backend-service.yaml
                            kubectl apply -f K8s/backend-deployment.yaml

                            echo "Deploying frontend..."

                            kubectl apply -f K8s/frontend-service.yaml
                            kubectl apply -f K8s/frontend-deployment.yaml

                            echo "Configuring application ingress..."

                            kubectl apply -f K8s/ingress.yaml

                            echo "Checking MongoDB deployment..."
                            kubectl rollout status deployment/mongodb \
                                -n ecommerce --timeout=180s

                            echo "Checking backend deployment..."
                            kubectl rollout status deployment/backend \
                                -n ecommerce --timeout=180s

                            echo "Checking frontend deployment..."
                            kubectl rollout status deployment/frontend \
                                -n ecommerce --timeout=180s

                            echo "Checking Kubernetes resources..."

                            kubectl get pods,services,ingress \
                                -n ecommerce

                            echo "EKS deployment completed successfully."
                        '''
                    }
                }
            }
        }

    }

    post {
        success {
            echo '✅ pipeline successful.'
        }

        failure {
            echo '❌ pipeline failed. Check the console output.'
        }
    }
}