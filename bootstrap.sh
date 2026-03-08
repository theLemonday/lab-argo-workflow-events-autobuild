#!/usr/bin/env bash
# bootstrap.sh
set -euo pipefail

CLUSTER=dev

# --- Namespaces ---
for ns in gitea argocd argo-events argo-workflows argo; do
  kubectl create ns $ns --dry-run=client -o yaml | kubectl apply -f -
done

# --- Gitea ---
helm repo add gitea-charts https://dl.gitea.com/charts/
helm upgrade --install gitea gitea-charts/gitea \
  -n gitea -f manifests/gitea/values.yaml \
  --wait

helm repo add argo https://argoproj.github.io/argo-helm
helm repo update

helm upgrade --install argo-workflows argo/argo-workflows \
  -n argo \
  -f manifests/argo-workflows/values.yaml \
  --wait

helm upgrade --install argo-events argo/argo-events \
  -n argo-events \
  -f manifests/argo-events/values.yaml \
  --wait

# --- ArgoCD ---
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# --- RBAC: let Argo Events submit workflows ---
kubectl apply -f manifests/argo-events/rbac.yaml

echo "Done. Run: kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
