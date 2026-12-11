#!/bin/bash
# scripts/cleanup.sh — Mandatory FinOps teardown across all 3 Learner Lab Accounts
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "=== [1/5] Uninstalling Retail Helm release & deleting Services in 'retail' namespace ==="
helm uninstall retail -n retail || true
kubectl delete svc --all -n retail --ignore-not-found=true || true

echo "=== [2/5] Uninstalling Prometheus Helm release in 'monitoring' ==="
helm uninstall monitoring -n monitoring || true

echo "=== [3/5] Deleting PersistentVolumeClaims in 'monitoring' namespace ==="
kubectl delete pvc --all -n monitoring --ignore-not-found=true || true

echo "=== [4/5] Running Terraform Destroy across all 3 Accounts ==="
cd "$PROJECT_ROOT/terraform"
terraform destroy -auto-approve

echo "=== [5/5] Multi-Account CLI Verification of Cleanup ==="
for p in shopops_db shopops_edge shopops_core; do
  echo "--- Profile: $p ---"
  echo "  EC2 shopops : $(aws ec2 describe-instances --profile "$p" --region us-east-1 --filters "Name=tag:Project,Values=shopops" "Name=instance-state-name,Values=pending,running,stopping,stopped" --query 'Reservations[*].Instances[*].[InstanceId,State.Name]' --output text | tr '\n' ' ')"
  echo "  EKS clusters: $(aws eks list-clusters --profile "$p" --region us-east-1 --query 'clusters' --output text)"
  echo "  ALBs        : $(aws elbv2 describe-load-balancers --profile "$p" --region us-east-1 --query 'LoadBalancers[*].LoadBalancerName' --output text)"
  echo "  ElastiCache : $(aws elasticache describe-cache-clusters --profile "$p" --region us-east-1 --query 'CacheClusters[*].CacheClusterId' --output text)"
  echo "  DynamoDB    : $(aws dynamodb list-tables --profile "$p" --region us-east-1 --query 'TableNames' --output text)"
done
echo "=== FinOps Cleanup Complete ==="
