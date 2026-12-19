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
    - name: buildkit
      image: moby/buildkit:rootless
      command: ["sh", "-c", "sleep infinity"]
      tty: true
      env:
        - name: BUILDKITD_FLAGS
          value: "--oci-worker-no-process-sandbox"
      securityContext:
        seccompProfile:
          type: Unconfined
        appArmorProfile:
          type: Unconfined
        runAsUser: 1000
        runAsGroup: 1000
      resources:
        requests:
          cpu: 250m
          memory: 512Mi
        limits:
          cpu: "1"
          memory: 2Gi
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
  
        stage('Build and Push Images') {
            steps {
                script {
                    env.IMAGE_TAG = sh(
                        script: 'git rev-parse --short=12 HEAD',
                        returnStdout: true
                    ).trim()
                }

                container('aws') {
                    sh '''
                        set +x
                        mkdir -p "$WORKSPACE/.docker"
                        PASSWORD=$(aws ecr get-login-password --region us-east-1)
                        AUTH=$(printf "AWS:%s" "$PASSWORD" | base64 -w0)
                        printf '{"auths":{"581237505507.dkr.ecr.us-east-1.amazonaws.com":{"auth":"%s"}}}' "$AUTH" > "$WORKSPACE/.docker/config.json"
                    '''
                }

                container('buildkit') {
                    sh '''
                        export DOCKER_CONFIG="$WORKSPACE/.docker"

                        buildctl-daemonless.sh build \
                          --frontend dockerfile.v0 \
                          --local context=application/backend \
                          --local dockerfile=application/backend \
                          --output type=image,name=581237505507.dkr.ecr.us-east-1.amazonaws.com/secure-gitops-backend:${IMAGE_TAG},push=true

                        buildctl-daemonless.sh build \
                          --frontend dockerfile.v0 \
                          --local context=application/frontend \
                          --local dockerfile=application/frontend \
                          --output type=image,name=581237505507.dkr.ecr.us-east-1.amazonaws.com/secure-gitops-frontend:${IMAGE_TAG},push=true
                    '''
                }
            }
        }
}  
post {
    always { echo 'CI run finished.' }
  }
}
