pipeline {
    agent any

    environment {
        // --- CONFIGURE THESE ---
        DOCKERHUB_REPO     = "your-dockerhub-username/cicd-demo-app"
        EC2_HOST           = "your-ec2-public-ip"
        EC2_USER           = "ubuntu"
        APP_PORT           = "3000"

        // Jenkins credential IDs (add these in Jenkins → Manage Credentials)
        DOCKERHUB_CREDS    = credentials('dockerhub-credentials')
        EC2_SSH_KEY        = credentials('ec2-ssh-key')
    }

    stages {

        stage('Checkout') {
            steps {
                echo '📥 Cloning repository...'
                checkout scm
            }
        }

        stage('Install & Test') {
            steps {
                echo '🧪 Installing dependencies and running tests...'
                dir('app') {
                    sh 'npm install'
                    sh 'npm test'
                }
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: 'app/coverage/**/*.xml'
                }
            }
        }

        stage('Docker Build') {
            steps {
                echo '🐳 Building Docker image...'
                script {
                    def imageTag = "${DOCKERHUB_REPO}:${env.BUILD_NUMBER}"
                    def latestTag = "${DOCKERHUB_REPO}:latest"
                    sh "docker build -t ${imageTag} -t ${latestTag} ."
                    env.IMAGE_TAG = imageTag
                }
            }
        }

        stage('Docker Push') {
            steps {
                echo '📤 Pushing image to Docker Hub...'
                sh """
                    echo \$DOCKERHUB_CREDS_PSW | docker login -u \$DOCKERHUB_CREDS_USR --password-stdin
                    docker push ${DOCKERHUB_REPO}:${env.BUILD_NUMBER}
                    docker push ${DOCKERHUB_REPO}:latest
                    docker logout
                """
            }
        }

        stage('Deploy to EC2') {
            steps {
                echo '🚀 Deploying to AWS EC2...'
                sh """
                    ssh -o StrictHostKeyChecking=no \
                        -i \$EC2_SSH_KEY \
                        ${EC2_USER}@${EC2_HOST} '

                        # Pull latest image
                        docker pull ${DOCKERHUB_REPO}:latest

                        # Stop and remove old container (ignore errors if not running)
                        docker stop cicd-demo-app 2>/dev/null || true
                        docker rm   cicd-demo-app 2>/dev/null || true

                        # Run new container
                        docker run -d \
                            --name cicd-demo-app \
                            --restart always \
                            -p ${APP_PORT}:3000 \
                            -e NODE_ENV=production \
                            -e APP_VERSION=${env.BUILD_NUMBER} \
                            ${DOCKERHUB_REPO}:latest

                        # Clean up old images
                        docker image prune -f
                    '
                """
            }
        }

        stage('Health Check') {
            steps {
                echo '✅ Verifying deployment...'
                sh """
                    sleep 10
                    curl -f http://${EC2_HOST}:${APP_PORT}/health || exit 1
                    echo "Deployment verified successfully!"
                """
            }
        }
    }

    post {
        success {
            echo "✅ Pipeline SUCCESS — Build #${env.BUILD_NUMBER} deployed."
        }
        failure {
            echo "❌ Pipeline FAILED — Check logs above."
        }
        always {
            // Clean up local Docker images after each build
            sh "docker rmi ${DOCKERHUB_REPO}:${env.BUILD_NUMBER} 2>/dev/null || true"
        }
    }
}
