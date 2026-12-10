#!/bin/bash
set -e
kind create cluster --name demo-cluster --config kind-config.yaml
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
kubectl patch deployment ingress-nginx-controller -n ingress-nginx --type=merge -p '{"spec":{"template":{"spec":{"nodeSelector":{"ingress-ready":"true","kubernetes.io/os":"linux"},"tolerations":[{"key":"node-role.kubernetes.io/control-plane","operator":"Equal","effect":"NoSchedule"}]}}}}'
kubectl rollout status deployment/ingress-nginx-controller -n ingress-nginx --timeout=180s
[ -d game-src ] || { git clone --depth 1 https://github.com/gabrielecirulli/2048.git game-src && rm -rf game-src/.git; }
docker build -t game-2048:local .
kind load docker-image game-2048:local --name demo-cluster
kubectl apply -f 2048-app.yaml
kubectl rollout status deployment/deployment-2048 -n game-2048 --timeout=120s
echo "Waiting for the ingress to start routing..."
for i in $(seq 1 30); do
  if curl -s -o /dev/null -w '%{http_code}' http://localhost:8080 | grep -q 200; then
    echo "Ready! Open http://localhost:8080"
    exit 0
  fi
  sleep 2
done
echo "Ingress is not routing yet. Check: kubectl get ingress -n game-2048"
exit 1
