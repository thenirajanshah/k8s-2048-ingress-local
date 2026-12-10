# Kubernetes 2048: Ingress Routing on kind (Local Rehearsal of an EKS + ALB Project)

A zero-cost local version of the "deploy an app on EKS behind an Application Load Balancer" project, built on `kind` with the NGINX ingress controller. The Kubernetes concepts are the same as on EKS: Deployment, Service, Ingress, and an ingress controller.

## Architecture

```
Browser -> localhost:8080 -> NGINX Ingress Controller -> Service (ClusterIP) -> 5 x Pod (2048 game)
```

- 3-node kind cluster (1 control-plane, 2 workers)
- Custom Docker image: the open-source 2048 game served by nginx
- Namespace `game-2048` holds the Deployment (5 replicas), Service, and Ingress

## Local vs AWS EKS

| Concern | This repo (local) | AWS EKS version |
|---|---|---|
| Cluster | `kind` | `eksctl create cluster` (Fargate) |
| Ingress controller | NGINX | AWS Load Balancer Controller |
| Ingress class | `nginx` | `alb` |
| Load balancer | NGINX pod on the control-plane node | Application Load Balancer |
| Pod permissions | not needed | IAM role + OIDC provider for the controller's service account |
| Compute | Docker containers as nodes | Fargate profile for the namespace |
| Cost | free | EKS control plane, NAT gateway, ALB, Fargate |

On AWS the Ingress also needs the annotations `alb.ingress.kubernetes.io/scheme: internet-facing` and `alb.ingress.kubernetes.io/target-type: ip`.

## Quick start

Requirements: Docker, kind, kubectl (tested on WSL2 Ubuntu).

```bash
git clone https://github.com/thenirajanshah/k8s-2048-ingress-local.git
cd k8s-2048-ingress-local
./setup.sh
```

Open http://localhost:8080. Clean up with `./teardown.sh`.

## What I tested

- **From-scratch rebuild:** deleted the cluster and recreated everything with `./setup.sh`
- **Self-healing:** deleted a pod and Kubernetes created a replacement within seconds while the game stayed up
- **Scaling:** scaled the Deployment from 5 to 10 replicas and back with `kubectl scale`; the new pods reached Running in about a second

## Troubleshooting notes

1. **Port 80 already in use:** a host nginx held port 80, so kind failed with "address already in use". Fixed by mapping host ports 8080/8443 in `kind-config.yaml`.
2. **ImagePullBackOff:** the public ECR image from the original tutorial no longer exists. I built my own image from the open-source 2048 game and loaded it into the cluster with `kind load docker-image`.
3. **Connection reset on localhost:8080:** the ingress controller was scheduled on a worker node, but only the control-plane node has the host port mapping. Fixed by pinning the controller to the node labeled `ingress-ready=true`.
4. **404 right after setup:** the controller needs a few seconds to load the new Ingress rule. `setup.sh` now waits until the app returns 200.

## Screenshots

![Game](screenshots/game.png)
![Pods](screenshots/pods.png)
![Self-healing](screenshots/self-healing.png)
![Scaling](screenshots/scaling.png)

## Next steps

- Run the same app on real EKS with the AWS Load Balancer Controller
- Provision the cluster with Terraform