#!/bin/bash
# scripts/setup-kubeconfig.sh — Configure kubectl for EKS on operator machine and Jenkins EC2
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
SSH_KEY="${HOME}/.ssh/shopops-key"

cd "$PROJECT_ROOT/terraform"
CLUSTER_NAME=$(terraform output -raw eks_cluster_name)
JENKINS_PUB=$(terraform output -raw jenkins_public_ip)

echo "Ensuring voclabs EKS cluster-admin access entry exists..."
ACCOUNT_ID=$(aws sts get-caller-identity --profile shopops_core --query Account --output text)
VOCLABS_ARN="arn:aws:iam::${ACCOUNT_ID}:role/voclabs"
aws eks create-access-entry --profile shopops_core --region us-east-1 --cluster-name "$CLUSTER_NAME" --principal-arn "$VOCLABS_ARN" >/dev/null 2>&1 || true
aws eks associate-access-policy --profile shopops_core --region us-east-1 --cluster-name "$CLUSTER_NAME" --principal-arn "$VOCLABS_ARN" --policy-arn "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy" --access-scope type=cluster >/dev/null 2>&1 || true

echo "Configuring local kubectl for EKS ($CLUSTER_NAME)..."
aws eks update-kubeconfig --profile shopops_core --name "$CLUSTER_NAME" --region us-east-1
echo "Approving any pending kubelet-serving CSRs (required for LabRole nodes)..."
kubectl get csr -o name | xargs -r kubectl certificate approve >/dev/null 2>&1 || true
kubectl get nodes -o wide

echo "Ensuring EKS worker nodes allow IMDS hop limit 2 for Pod LabRole credentials..."
for id in $(aws ec2 describe-instances --profile shopops_core --region us-east-1 --filters "Name=tag:eks:cluster-name,Values=${CLUSTER_NAME}" "Name=instance-state-name,Values=running" --query 'Reservations[*].Instances[*].InstanceId' --output text); do
  aws ec2 modify-instance-metadata-options --profile shopops_core --region us-east-1 --instance-id "$id" --http-put-response-hop-limit 2 --http-tokens optional --http-endpoint enabled >/dev/null
done

echo "Configuring Jenkins EC2 ($JENKINS_PUB) kubeconfig via LabInstanceProfile..."
for i in $(seq 1 30); do
  if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -i "$SSH_KEY" ec2-user@"$JENKINS_PUB" "sudo test -d /var/lib/jenkins/.kube" 2>/dev/null; then
    break
  fi
  echo "  [$i/30] Waiting for Jenkins EC2 bootstrap..."
  sleep 10
done

ssh -o StrictHostKeyChecking=no -i "$SSH_KEY" ec2-user@"$JENKINS_PUB" "
  sudo -u jenkins aws eks update-kubeconfig --name '${CLUSTER_NAME}' --region us-east-1 --kubeconfig /var/lib/jenkins/.kube/config
"
JENKINS_PRIV_DNS=$(ssh -o StrictHostKeyChecking=no -i "$SSH_KEY" ec2-user@"$JENKINS_PUB" "hostname -f")
echo "Binding Jenkins EC2 identity (system:node:${JENKINS_PRIV_DNS}) to cluster-admin..."
kubectl create clusterrolebinding shopops-jenkins-admin --clusterrole=cluster-admin --user="system:node:${JENKINS_PRIV_DNS}" --dry-run=client -o yaml | kubectl apply -f -
ssh -o StrictHostKeyChecking=no -i "$SSH_KEY" ec2-user@"$JENKINS_PUB" "sudo -u jenkins kubectl get nodes"
echo "Jenkins EC2 EKS kubeconfig configured!"
