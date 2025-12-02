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
sleep 10 # Delay to allow pods to start
kubectl wait --for=condition=Ready pods --all --timeout=300s 2>/dev/null || echo "Pods starting..."
sleep 5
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

# Delete existing CNI if present
minikube ssh -- sudo rm -rf /etc/cni/net.d/*

# Install Calico CNI for advanced NetworkPolicies
echo ""
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.27.0/manifests/calico.yaml

echo "Waiting for Calico to be ready..."
sleep 15 # Initial delay for Calico components to start
kubectl wait --for=condition=Ready pods -l k8s-app=calico-node -n kube-system --timeout=300s 2>/dev/null || echo "Calico starting..."
kubectl wait --for=condition=Ready pods -l k8s-app=calico-kube-controllers -n kube-system --timeout=300s 2>/dev/null || echo "Calico controllers starting..."
sleep 5 # Additional wait to ensure stability

echo "Calico installed successfully!"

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

echo ""
echo " Task 2: Network Security Setup Complete!"
echo ""
echo "NetworkPolicies Applied:"
kubectl get networkpolicy
echo ""

# Wait for default service account
echo "Waiting for default service account..."
until kubectl get serviceaccount default &> /dev/null; do
  sleep 2
done

# Deploy test clients
echo "  → Deploying test clients..."
kubectl apply -f deployment/test-clients.yaml

# Wait for test clients to be ready
echo "Waiting for test clients to be ready..."
kubectl wait --for=condition=Ready pod/traffic-client --timeout=120s
kubectl wait --for=condition=Ready pod/attacker-client --timeout=120s

# Show deployed resources
echo ""
echo "Deployment complete!"
echo ""
echo "Pods:"
kubectl get pods
echo ""
echo "Services:"
kubectl get services

# Display next steps for dashboard usage
echo ""
echo "========================================="
echo "  Next Steps: Using the Dashboard"
echo "========================================="
echo ""
echo "1. Generate monitoring data:"
echo "   virtualenv .venv"
echo "   source .venv/bin/activate"
echo "   cd traffic-tests"
echo "   pip install -r requirements.txt"
echo "   python monitor.py"
echo ""
echo "2. Start the dashboard server:"
echo "   cd dashboard"
echo "   python3 -m http.server 3000"
echo ""
echo "3. Open in browser: http://localhost:3000"
echo ""
echo "Note: Keep the server running in a separate terminal"
echo "      to view the dashboard."
echo ""
