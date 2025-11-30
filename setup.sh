#!/bin/bash

echo "========================================="
echo "  Firewall-Simulator Setup"
echo "========================================="
echo ""

# Start Minikube if not running
echo "Step 1: Starting Minikube cluster..."
if ! minikube status &> /dev/null; then
    minikube start --driver=docker
else
    echo "Minikube already running"
fi

# Wait for cluster to be ready
echo "Waiting for cluster to be ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=300s
echo "Cluster is ready"
echo ""

# Deploy applications
echo "Step 2: Deploying applications..."

echo "  → Deploying Database..."
kubectl apply -f deployment/db-deployment.yaml
kubectl apply -f deployment/db-service.yaml

echo "  → Deploying Backend..."
kubectl apply -f deployment/backend-deployment.yaml
kubectl apply -f deployment/backend-service.yaml

echo "  → Deploying Frontend..."
kubectl apply -f deployment/frontend-deployment.yaml
kubectl apply -f deployment/frontend-service.yaml

# Wait for pods to be ready
echo ""
echo "Waiting for pods to be ready..."
kubectl wait --for=condition=Ready pods --all --timeout=300s
echo ""

# Task 2: Network Security & Policy Development
# Firewall-Simulator Project - NetworkPolicies for Task 1 Applications
# This script secures Kbustos23's Task 1 infrastructure with zero-trust networking

echo " Task 2: Network Security & Policy Development"
echo "Integrating with Task 1's Firewall-Simulator infrastructure..."
echo ""

# Verify Task 1 is running
echo "Checking for Task 1 applications from Firewall-Simulator..."
if ! kubectl get pods -l app=frontend &> /dev/null; then
    echo " Task 1 applications not found!"
    echo "Please deploy Task 1 first: https://github.com/Kbustos23/Firewall-Simulator-"
    echo "Run: git clone https://github.com/Kbustos23/Firewall-Simulator-.git"
    echo "Then: cd Firewall-Simulator- && chmod +x setup.sh && ./setup.sh"
    exit 1
fi

echo " Task 1 applications detected!"
echo "Found Task 1 pods:"
kubectl get pods -l 'app in (frontend,backend,db)' -o wide

echo ""
echo "Found Task 1 services:"
kubectl get services -l 'app in (frontend,backend,db)'

# Install Calico CNI for advanced NetworkPolicies
echo ""
echo "Installing Calico CNI for advanced networking capabilities..."
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.26.4/manifests/tigera-operator.yaml
kubectl wait --for=condition=Available deployment/tigera-operator -n tigera-operator --timeout=300s

cat <<EOF | kubectl apply -f -
apiVersion: operator.tigera.io/v1
kind: Installation
metadata:
  name: default
spec:
  calicoNetwork:
    ipPools:
    - blockSize: 26
      cidr: 192.168.0.0/16
      encapsulation: VXLANCrossSubnet
      natOutgoing: Enabled
EOF

kubectl wait --for=condition=Ready pods -l k8s-app=calico-node -n calico-system --timeout=300s

# Apply NetworkPolicies to secure Task 1's applications
echo ""
echo "Applying NetworkPolicies to secure Task 1's infrastructure..."

echo "Applying: Default Deny All (Zero-Trust Foundation)"
kubectl apply -f deployment/network-policies/default-deny-policy.yaml

echo "Applying: DNS Resolution Policy (Maintain Functionality)"
kubectl apply -f deployment/network-policies/dns-policy.yaml

echo "Applying: Frontend External Access (Preserve NodePort)"
kubectl apply -f deployment/network-policies/frontend-policy.yaml

echo "Applying: Backend Security Policy (Frontend → Backend Only)"
kubectl apply -f deployment/network-policies/backend-policy.yaml

echo "Applying: Database Security Policy (Backend → Database Only)"
kubectl apply -f deployment/network-policies/database-policy.yaml

# Wait for pods to be ready
echo ""
echo "Step 3: Waiting for pods to be ready..."
kubectl wait --for=condition=Ready pods --all --timeout=300s

echo ""
echo " Task 2: Network Security Setup Complete!"
echo ""
echo "NetworkPolicies Applied:"
kubectl get networkpolicy
echo ""

# Show deployed resources
echo ""
echo "Deployment complete!"
echo ""
echo "Pods:"
kubectl get pods
echo ""
echo "Services:"
kubectl get services

# Get frontend URL
echo ""
echo "========================================="
echo "  Access Frontend Application:"
echo "========================================="
minikube service frontend-service --url
echo ""
echo "Copy the URL above and paste it into your browser"
echo ""
