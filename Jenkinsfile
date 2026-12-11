// Jenkinsfile — ShopOps Automated CI/CD Pipeline (Account 3: EKS + ECR + Trivy + SNS Status Email)

pipeline {
    agent any

    environment {
        AWS_REGION  = 'us-east-1'
        CLUSTER     = 'eks-shopops'
        ECR_NAME    = 'retail-ui'
        SNS_TOPIC   = 'shopops-alerts'
        KUBECONFIG  = '/var/lib/jenkins/.kube/config'
    }

    stages {
        stage('Resolve AWS Account & ECR') {
            steps {
                script {
                    env.AWS_ACCOUNT = sh(
                        script: 'aws sts get-caller-identity --query Account --output text',
                        returnStdout: true
                    ).trim()
                    env.ECR_REPO  = "${env.AWS_ACCOUNT}.dkr.ecr.${env.AWS_REGION}.amazonaws.com/${env.ECR_NAME}"
                    env.IMAGE_TAG = "${env.ECR_REPO}:${env.BUILD_NUMBER}"
                    env.SNS_ARN   = "arn:aws:sns:${env.AWS_REGION}:${env.AWS_ACCOUNT}:${env.SNS_TOPIC}"
                    echo "Target ECR Image: ${env.IMAGE_TAG}"
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                sh "docker build -t ${IMAGE_TAG} src/ui"
            }
        }

        stage('Trivy Security Scan') {
            steps {
                sh "TMPDIR=/var/lib/jenkins/tmp trivy image --cache-dir /var/lib/jenkins/.cache/trivy --severity HIGH,CRITICAL --exit-code 0 ${IMAGE_TAG}"
            }
        }

        stage('Push to Amazon ECR') {
            steps {
                sh """
                    aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${AWS_ACCOUNT}.dkr.ecr.${AWS_REGION}.amazonaws.com
                    docker push ${IMAGE_TAG}
                """
            }
        }

        stage('Deploy to Amazon EKS') {
            steps {
                sh """
                    aws eks update-kubeconfig --name ${CLUSTER} --region ${AWS_REGION}
                    kubectl set image deployment/ui ui=${IMAGE_TAG} -n retail
                    kubectl rollout status deployment/ui -n retail --timeout=180s
                    kubectl get pods -n retail -l app.kubernetes.io/name=ui
                """
            }
        }
    }

    post {
        success {
            sh """
                aws sns publish --region ${AWS_REGION} --topic-arn ${env.SNS_ARN} \
                  --subject "[ShopOps CI/CD] Deployment SUCCESS - Build #${BUILD_NUMBER}" \
                  --message "ShopOps CI/CD Pipeline completed successfully.
Build Number : #${BUILD_NUMBER}
Commit       : ${env.GIT_COMMIT ?: 'N/A'}
Deployed Img : ${env.IMAGE_TAG ?: 'N/A'}
Target EKS   : ${CLUSTER} (namespace: retail)
Status       : Rolling update verified via kubectl rollout status." || true
            """
            cleanWs()
        }
        failure {
            sh """
                SNS_TARGET="${env.SNS_ARN ?: ''}"
                if [ -z "\$SNS_TARGET" ]; then
                  ACCT=\$(aws sts get-caller-identity --query Account --output text || true)
                  SNS_TARGET="arn:aws:sns:${AWS_REGION}:\${ACCT}:${SNS_TOPIC}"
                fi
                aws sns publish --region ${AWS_REGION} --topic-arn "\$SNS_TARGET" \
                  --subject "[ShopOps CI/CD] Deployment FAILED - Build #${BUILD_NUMBER}" \
                  --message "ShopOps CI/CD Pipeline failed at Build #${BUILD_NUMBER}. Check Jenkins console at ${env.BUILD_URL ?: 'N/A'}." || true
            """
            cleanWs()
        }
    }
}
