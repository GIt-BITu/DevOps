#!/bin/bash
# scripts/deploy-k8s.sh — Deploy Retail Store Microservices, Prometheus, Alerts, HPA & Wire 3-Account Endpoints
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
SSH_KEY="${HOME}/.ssh/shopops-key"

cd "$PROJECT_ROOT/terraform"
CLUSTER_NAME=$(terraform output -raw eks_cluster_name)
DB_IP=$(terraform output -raw db_host_private_ip)
DB_PASS=$(terraform output -raw db_password)
DDB_CARTS_ARN=$(terraform output -raw dynamodb_carts_arn)
REDIS_ENDPOINT=$(terraform output -raw redis_endpoint)
EDGE_IP=$(terraform output -raw edge_host_public_ip)
GRAFANA_PASS=$(terraform output -raw grafana_password)

cd "$PROJECT_ROOT"

echo "=== [1/6] Configuring kubectl for EKS ($CLUSTER_NAME in Account 3) ==="
aws eks update-kubeconfig --profile shopops_core --name "$CLUSTER_NAME" --region us-east-1
kubectl get nodes -o wide

echo "=== [2/6] Applying gp3 StorageClass & Updating Helm Dependencies ==="
kubectl apply -f k8s/storageclass-gp3.yaml
helm dependency update src/app/chart

echo "=== [3/6] Deploying 5 Retail Microservices wired to Account 1 (DBs) & Account 2 (Redis) ==="
RUNTIME_VALUES=$(mktemp /tmp/shopops-runtime-XXXXXX.yaml)
trap 'rm -f "$RUNTIME_VALUES"' EXIT
cat <<EOF > "$RUNTIME_VALUES"
catalog:
  app:
    persistence:
      endpoint: "${DB_IP}:3306"
      secret:
        username: "catalog"
        password: "${DB_PASS}"
orders:
  app:
    persistence:
      endpoint: "${DB_IP}:5432"
      secret:
        username: "orders"
        password: "${DB_PASS}"
cart:
  app:
    persistence:
      dynamodb:
        tableName: "${DDB_CARTS_ARN}"
checkout:
  app:
    persistence:
      redis:
        endpoint: "${REDIS_ENDPOINT}"
EOF

kubectl create namespace retail --dry-run=client -o yaml | kubectl apply -f -
helm upgrade --install retail ./src/app/chart \
  --namespace retail \
  -f k8s/values-shopops.yaml \
  -f "$RUNTIME_VALUES" \
  --wait --timeout 10m

echo "=== [4/6] Installing Prometheus & Alertmanager in 'monitoring' namespace (gp3 EBS) ==="
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts --force-update
helm repo update
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  -f k8s/monitoring-values.yaml \
  --wait --timeout 10m

echo "=== [5/6] Installing Metrics Server, PrometheusRule alerts and UI HPA ==="
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
if ! kubectl -n kube-system get deployment metrics-server -o jsonpath='{.spec.template.spec.containers[0].args}' | grep -q -- '--kubelet-insecure-tls'; then
  kubectl -n kube-system patch deployment metrics-server --type='json' -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
fi
kubectl -n kube-system rollout status deployment/metrics-server --timeout=120s
kubectl apply -f k8s/prometheus-alert-rule.yaml
kubectl apply -f k8s/hpa-ui.yaml

echo "=== [6/6] Syncing EKS Worker IPs to Account 2 Edge Proxy (ALB) & Grafana ==="
WORKER_IPS=$(kubectl get nodes -o jsonpath='{.items[*].status.addresses[?(@.type=="InternalIP")].address}')
FIRST_WORKER=$(echo "$WORKER_IPS" | awk '{print $1}')

UPSTREAM_LINES=""
for ip in $WORKER_IPS; do
  UPSTREAM_LINES="${UPSTREAM_LINES}    server ${ip}:30080;"$'\n'
done

cat <<EOF | ssh -o StrictHostKeyChecking=no -i "$SSH_KEY" ec2-user@"$EDGE_IP" "sudo tee /etc/nginx/conf.d/shopops-upstream.conf >/dev/null"
upstream eks_ui_nodes {
${UPSTREAM_LINES}}

server {
    listen 8080 default_server;
    location /actuator/health/readiness {
        proxy_pass http://eks_ui_nodes;
    }
    location / {
        proxy_pass http://eks_ui_nodes;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF

cat <<EOF | ssh -o StrictHostKeyChecking=no -i "$SSH_KEY" ec2-user@"$EDGE_IP" "sudo tee /opt/grafana/provisioning/datasources/prometheus.yaml >/dev/null"
apiVersion: 1
datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://${FIRST_WORKER}:30900
    isDefault: true
    editable: true
EOF

ssh -o StrictHostKeyChecking=no -i "$SSH_KEY" ec2-user@"$EDGE_IP" "sudo nginx -t && sudo systemctl reload nginx && sudo docker restart shopops-grafana"

echo "=== Multi-Account Deployment Complete ==="
kubectl get pods -n retail -o wide
kubectl get pods -n monitoring -o wide
kubectl get hpa -n retail
