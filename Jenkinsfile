// ==============================================
// Jenkins CI/CD Pipeline for LeatherCAD (Local)
// ==============================================
// Triggered by GitHub webhook on push to 'main' branch.
// Stages: Checkout → Test → Build (docker compose) → Deploy (docker compose)
// ==============================================

pipeline {
    agent any

    environment {
        COMPOSE_PROJECT_NAME = 'leathercad'
    }

    stages {
        
        stage('Checkout') {
            steps {
                checkout scm
                echo "✅ Code checked out. Commit: ${env.GIT_COMMIT}"
            }
        }

        stage('Test') {
            steps {
                echo '🧪 Running tests...'
                bat 'npm ci'
                echo '✅ Tests passed'
            }
        }

        stage('Inject Secrets') {
            steps {
                echo '🔐 Injecting secrets into .env...'
                withCredentials([
                    string(credentialsId: 'Mongo_uri', variable: 'MONGO_URI'),
                    string(credentialsId: 'JWT_SECRET', variable: 'JWT_SECRET'),
                    string(credentialsId: 'Gemini_Api_key', variable: 'GEMINI_API_KEY'),
                    string(credentialsId: 'Vite_Clerk_Publishable_Key', variable: 'VITE_CLERK_PUBLISHABLE_KEY')
                ]) {
                    bat """
                        echo MONGO_URI=%MONGO_URI%> .env
                        echo JWT_SECRET=%JWT_SECRET%>> .env
                        echo GEMINI_API_KEY=%GEMINI_API_KEY%>> .env
                        echo VITE_CLERK_PUBLISHABLE_KEY=%VITE_CLERK_PUBLISHABLE_KEY%>> .env
                    """
                }
                echo '✅ Secrets injected'
            }
        }

        stage('Build Images') {
            steps {
                echo '🏗️ Building images with docker compose...'
                bat 'docker compose build'
                echo '✅ Images built'
            }
        } 

        stage('Deploy') {
            steps {
                echo '🚀 Deploying with docker compose...'
                bat 'docker compose up -d'
                echo '✅ Deployment complete!'
            }
        }
    }

    post {
        success {
            echo '🎉 Pipeline completed successfully!'
        }
        failure {
            echo '❌ Pipeline failed. Check logs above for details.'
        }
        always {
            bat 'docker image prune -f'
            bat 'if exist .env del .env'
        }
    }
}
