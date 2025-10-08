#!/bin/bash

# ==========================================
# Install and Configure ArgoCD on AKS
# ==========================================

set -e

# Step 1: Create Namespace and Install ArgoCD
echo "📦 Installing ArgoCD..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Step 2: Wait for ArgoCD components to be ready
echo "⏳ Waiting for ArgoCD pods to be ready..."
kubectl wait --for=condition=Ready pods --all -n argocd --timeout=600s

# Step 3: Get Initial Admin Password
echo "🔑 Retrieving ArgoCD initial admin password..."
ARGOCD_INITIAL_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d)
echo "ArgoCD Admin Password: $ARGOCD_INITIAL_PASSWORD"

# Step 4: Expose ArgoCD Server via LoadBalancer (for AKS)
echo "🌐 Exposing ArgoCD Server via LoadBalancer..."
kubectl patch svc argocd-server -n argocd -p '{"spec": {"type": "LoadBalancer"}}'

# Wait until external IP is assigned
echo "⏳ Waiting for external IP..."
sleep 10
while true; do
  EXTERNAL_IP=$(kubectl get svc argocd-server -n argocd --output jsonpath='{.status.loadBalancer.ingress[0].ip}')
  if [ -n "$EXTERNAL_IP" ]; then
    echo "✅ External IP assigned: $EXTERNAL_IP"
    break
  fi
  echo "Waiting for external IP..."
  sleep 10
done

# Step 5: Install ArgoCD CLI
echo "💻 Installing ArgoCD CLI..."
sudo curl -sSL -o /usr/local/bin/argocd \
  https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
sudo chmod +x /usr/local/bin/argocd

# Step 6: Login via CLI
echo "🔐 Logging into ArgoCD CLI..."
argocd login $EXTERNAL_IP --username admin --password $ARGOCD_INITIAL_PASSWORD --insecure

# Step 7: Print access details
echo "🎉 ArgoCD installation and setup complete!"
echo "------------------------------------------------------"
echo "🌍 Access the ArgoCD UI:  https://$EXTERNAL_IP"
echo "👤 Username: admin"
echo "🔑 Password: $ARGOCD_INITIAL_PASSWORD"
echo "------------------------------------------------------"
