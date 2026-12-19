pipeline {
  agent {
    kubernetes {
      cloud 'eks-kubernetes'
      inheritFrom 'devsecops-agent'
      defaultContainer 'jnlp'
      yaml '''
spec:
  serviceAccountName: jenkins-agent
  containers:
    - name: node
      image: public.ecr.aws/docker/library/node:24-alpine
      command: ["cat"]
      tty: true
      resources:
        requests: { cpu: 200m, memory: 384Mi }
        limits: { memory: 1Gi }
    - name: aws
      image: public.ecr.aws/aws-cli/aws-cli:latest
      command: ["cat"]
      tty: true
      resources:
        requests: { cpu: 50m, memory: 64Mi }
        limits: { memory: 256Mi }
    - name: trivy
      image: public.ecr.aws/aquasecurity/trivy:latest
      command: ["cat"]
      tty: true
      resources:
        requests: { cpu: 100m, memory: 256Mi }
        limits: { memory: 768Mi }
'''
    }
  }

  environment {
    AWS_REGION = 'us-east-1'
    npm_config_cache = '/tmp/.npm'
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
        script {
          env.IMAGE_TAG = sh(script: 'git rev-parse --short=12 HEAD', returnStdout: true).trim()
        }
        echo "Commit ${env.IMAGE_TAG}"
      }
    }

    stage('Security Scan (filesystem)') {
      steps {
        container('trivy') {
          sh 'trivy fs --scanners vuln,misconfig,secret --severity HIGH,CRITICAL --exit-code 0 .'
        }
      }
    }

    stage('Backend Tests') {
      steps {
        container('node') {
          dir('application/backend') {
            sh 'npm ci'
            sh 'npm run lint --if-present'
            sh 'npm test'
          }
        }
      }
    }

    stage('Frontend Tests and Build') {
      steps {
        container('node') {
          dir('application/frontend') {
            sh 'npm ci'
            sh 'npm run lint --if-present'
            sh 'npm test'
            sh 'npm run build'
          }
        }
      }
    }

    stage('AWS Identity Check') {
      steps {
        container('aws') {
          sh 'aws sts get-caller-identity --query Arn --output text'
          sh 'aws ecr describe-repositories --repository-names secure-gitops-backend secure-gitops-frontend --region "$AWS_REGION" --query "repositories[].repositoryName" --output text'
        }
      }
    }
  }

  post {
    always { echo 'CI run finished.' }
  }
}
