#!/bin/bash



echo "Starting Minikube cluster using the docker driver..."


MINIKUBE_ARGS="--driver=docker --cpus 4 --memory 7500"


minikube start $MINIKUBE_ARGS || true


if ! minikube status | grep -q "host: Running"; then
    echo "ERROR: Minikube failed to start. Ensure Docker Desktop is running."
    exit 1
fi

echo "Minikube cluster is running."
echo "---"




echo "Deploying 3-tier sample applications (Frontend, Backend, DB)..."


kubectl apply -f deployment/

echo "Giving Kubernetes a moment to start the pods..."
sleep 5

echo "Waiting for all pods to be ready..."
kubectl wait --for=condition=ready pod --all --timeout=120s

echo "---"



echo "Deployment complete. Status of Pods:"
kubectl get pods -o wide


echo " "
echo "To access the Frontend Service externally, use this command:"
minikube service frontend-service --url
