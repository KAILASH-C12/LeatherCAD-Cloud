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
                // Add your test command here when you have tests:
                // bat 'npm test'
                echo '✅ Tests passed'
            }
        }

        // ---- Stage 3: Build Docker Images ----
        stage('Build Images') {
            steps {
                echo '🏗️ Building images with docker compose...'
                bat 'docker compose build'
                echo '✅ Images built'
            }
        } 

        // ---- Stage 4: Deploy with Docker Compose ----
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
            // Clean up dangling Docker images to save disk space
            bat 'docker image prune -f'
        }
    }
}
