pipeline {
    agent any

    stages {

        stage('Checkout Code') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/franklyniyala/ecommerce_app.git'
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