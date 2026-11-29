pipeline {
    agent any

    stages {

        stage('Checkout Code') {
            steps {
                git branch: 'main',
                url: 'https://github.com/franklyniyala/ecommerce_app.git'
            }
        }

        stage ('Test AWS ECR Authentication') {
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

                        echo "Authenticating docker with ECR..."
                        aws ecr get-login-password --region $AWS_DEFAULT_REGION | 
                        docker login --username AWS --password-std-in $ECR_REGISTRY
                        '''

                    }
                }
            }
        }

        post {
            success {
                echo '✅ AWS identity verified and ECR authentication successful.'
            }

            failure {
                echo '❌ AWS identity verification or ECR authentication failed.'
            }
        }

    }

}