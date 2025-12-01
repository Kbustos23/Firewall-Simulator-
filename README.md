# Firewall-Simulator

This repository contains the infrastructure setup for our Kubernetes Network Policy firewall project. The goal is to deploy a multi-tier microservice application and apply Calico NetworkPolicies to restrict traffic flows, simulating a zero-trust network environment.

---

## 💻 1. Infrastructure Setup (Role 1: K. Bustos)

### Prerequisites

You must have the following installed on your local machine:

- **Docker Desktop** (Running the Apple Silicon version for Mac users).
- **Minikube** (Installed via Homebrew/Chocolatey).
- **kubectl** (Installed via Homebrew/Chocolatey).

### Setup Instructions

Follow these steps to deploy the cluster and the sample application stack:

1.  **Clone the Repository:**
    ```bash
    git clone https://github.com/Kbustos23/Firewall-Simulator-.git
    cd Firewall-Simulator-
    ```
2.  **Run the Setup Script:** The script will start Minikube using the Docker driver and deploy all 6 Kubernetes manifest files (3 Deployments, 3 Services).
    ```bash
    chmod +x setup.sh
    ./setup.sh
    ```

### Verification (Confirm Working Environment)

Once the script completes, verify the applications are running:

1.  **Check Pod Status:** Ensure all 5 pods are in the **'Running'** state:
    ```bash
    kubectl get pods
    ```
2.  **Check Services:** Confirm the internal services are active:
    ```bash
    kubectl get services
    ```
3.  **Access Frontend:** The Web UI should be available at the URL output by the script. (Copy and paste into browser):
    ```bash
    minikube service frontend-service --url
    ```

---

## 🎨 2. App Architecture

Our application is a standard three-tier stack deployed using Kubernetes labels. **Role 2 (Network Security)** will use these specific labels to define all policy rules.

| Application  | Pod Label (`app`) | Tier Label (`tier`) | Function                                               |
| :----------- | :---------------- | :------------------ | :----------------------------------------------------- |
| **Frontend** | `app: frontend`   | `tier: web`         | Public-facing service, only accepts external traffic.  |
| **Backend**  | `app: backend`    | `tier: application` | API service, only accepts traffic from the Frontend.   |
| **Database** | `app: db`         | `tier: data`        | Redis database, only accepts traffic from the Backend. |

---

## 🖼️ 3. Pod Relationship Diagram

#my diagram here

## 4. Monitoring & Dashboard Development (Role 4: MonRos3)

The monitoring system collects network policy enforcement metrics and displays them in a real-time dashboard. It validates firewall rules by testing allowed and blocked traffic patterns.

### Components

- Monitoring Script
- Dashboard

### Metrics Collected

**Network Policy Metrics:**

- Total policy decisions (allow/deny counts)
- Policy violations attempted
- Top blocked connections

**Performance Metrics:**

- Request latency across service tiers
- Request success rates
- Response time distribution

**Security Metrics:**

- Unauthorized access attempts
- Policy coverage status
