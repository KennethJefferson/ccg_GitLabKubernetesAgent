# GitLab Kubernetes Agent - Usage Guide

This guide provides detailed step-by-step instructions for setting up and using the GitLab Kubernetes Agent.

## Table of Contents

1. [Infrastructure Setup](#1-infrastructure-setup)
2. [Agent Registration](#2-agent-registration)
3. [Agent Installation](#3-agent-installation)
4. [Pipeline Configuration](#4-pipeline-configuration)
5. [Deployment Workflow](#5-deployment-workflow)
6. [Verification](#6-verification)

---

## 1. Infrastructure Setup

### 1.1 Create GitLab Project

1. Log in to GitLab
2. Click **New Project**
3. Enter project name: `gitlab-agent-test`
4. Set visibility (Public recommended for learning)
5. Click **Create project**

### 1.2 Configure Branch Protection

**Important**: Ensure the main branch is unprotected for direct pushes:

1. Go to **Settings > Repository**
2. Expand **Protected branches**
3. If `main` is protected, click **Unprotect**

### 1.3 Create EKS Cluster

Using AWS Console:

1. Navigate to **EKS > Clusters**
2. Click **Create cluster**
3. Configure:
   - Name: `gitlab-agent-test`
   - Kubernetes version: `1.30`
   - Cluster service role: Select existing or create new
4. Configure networking:
   - VPC: Default VPC
   - Subnets: Select at least 2 subnets
   - Security groups: Default
5. Add default add-ons
6. Click **Create**

Wait 10-15 minutes for cluster creation.

### 1.4 Create Node Group

1. After cluster is active, go to **Compute > Add node group**
2. Configure:
   - Name: `gitlab-agent-nodes`
   - Instance type: `t3.medium`
   - Desired size: 2
3. Create node group

### 1.5 Launch Additional Server

For agent installation, create an EC2 instance:

```bash
# Instance configuration
Name: additional-server
Type: t3.medium
Storage: 50 GB
Instance type: Spot (to reduce costs)
```

---

## 2. Agent Registration

### 2.1 Navigate to Kubernetes Clusters

1. In GitLab project, go to **Operate > Kubernetes clusters**
2. Click **Connect a cluster**

### 2.2 Register Agent

1. Enter agent name: `agent-new`
2. Click **Register**
3. **Save the displayed commands** - they contain your unique token

Example output:
```bash
helm upgrade --install agent-new gitlab/gitlab-agent \
  --namespace gitlab-agent-agent-new \
  --create-namespace \
  --set image.tag=v17.3.0 \
  --set config.token=glagent-xxxxxxxxxxxxxxxx \
  --set config.kasAddress=wss://kas.gitlab.com
```

---

## 3. Agent Installation

### 3.1 Connect to Additional Server

```bash
ssh -i your-key.pem ec2-user@<server-ip>
```

### 3.2 Install kubectl

```bash
# Download kubectl
curl -O https://s3.us-west-2.amazonaws.com/amazon-eks/1.30.0/2024-05-12/bin/linux/amd64/kubectl

# Download checksum
curl -O https://s3.us-west-2.amazonaws.com/amazon-eks/1.30.0/2024-05-12/bin/linux/amd64/kubectl.sha256

# Verify checksum
sha256sum -c kubectl.sha256

# Verify with openssl (alternative)
openssl sha1 -sha256 kubectl

# Make executable
chmod +x ./kubectl

# Move to PATH
sudo mv ./kubectl /usr/local/bin/

# Verify installation
kubectl version --client
```

### 3.3 Install Helm

```bash
# Download Helm
curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3

# Make executable
chmod 700 get_helm.sh

# Install
./get_helm.sh

# Verify installation
helm version
```

### 3.4 Configure AWS CLI

```bash
# Configure AWS credentials
aws configure set aws_access_key_id YOUR_ACCESS_KEY
aws configure set aws_secret_access_key YOUR_SECRET_KEY
aws configure set region us-east-2

# Update kubeconfig for EKS
aws eks update-kubeconfig --name gitlab-agent-test --region us-east-2
```

### 3.5 Install GitLab Agent

```bash
# Add GitLab Helm repository
helm repo add gitlab https://charts.gitlab.io
helm repo update

# Install agent (use version from releases page if default fails)
helm upgrade --install agent-new gitlab/gitlab-agent \
  --namespace gitlab-agent-agent-new \
  --create-namespace \
  --set image.tag=v17.1.0-rc6 \
  --set config.token=YOUR_TOKEN \
  --set config.kasAddress=wss://kas.gitlab.com
```

### 3.6 Verify Agent Installation

```bash
# Check pods in agent namespace
kubectl get pods -n gitlab-agent-agent-new

# Expected output (after images are pulled):
# NAME                                    READY   STATUS    RESTARTS   AGE
# agent-new-gitlab-agent-xxxxxxxxx-xxxxx  1/1     Running   0          2m
```

### 3.7 Troubleshoot Image Pull Errors

If you see `ImagePullBackOff`:

1. Check [GitLab Agent Releases](https://gitlab.com/gitlab-org/cluster-integration/gitlab-agent/-/releases)
2. Find a stable version (1 week old recommended)
3. Reinstall with correct image tag:

```bash
helm upgrade --install agent-new gitlab/gitlab-agent \
  --namespace gitlab-agent-agent-new \
  --set image.tag=v17.1.0-rc6 \
  --set config.token=YOUR_TOKEN \
  --set config.kasAddress=wss://kas.gitlab.com
```

---

## 4. Pipeline Configuration

### 4.1 Create Agent Configuration File

In your GitLab repository, create `.gitlab/agents/agent-new/config.yaml`:

```yaml
# Agent configuration file
# Authorizes the agent to access this project

ci_access:
  projects:
    - id: your-group/gitlab-agent-test
```

**Important**: Replace `your-group/gitlab-agent-test` with your actual project path.

### 4.2 Create CI/CD Pipeline

Create `.gitlab-ci.yml`:

```yaml
# GitLab Kubernetes Agent Deployment Pipeline

variables:
  KUBE_CONTEXT: your-group/gitlab-agent-test:agent-new

stages:
  - configure
  - deploy

# AWS Configuration Job
aws-configuration:
  stage: configure
  tags:
    - ec2-runner
  script:
    - aws configure set aws_access_key_id $AWS_ACCESS_KEY_ID
    - aws configure set aws_secret_access_key $AWS_SECRET_ACCESS_KEY
    - aws configure set region $AWS_DEFAULT_REGION
  rules:
    - if: $CI_COMMIT_BRANCH == "main"

# Deployment Job
deploy:
  stage: deploy
  tags:
    - ec2-runner
  needs:
    - aws-configuration
  script:
    - kubectl config use-context $KUBE_CONTEXT
    - kubectl apply -f application.yml
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
```

### 4.3 Create Kubernetes Manifest

Create `application.yml`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: gitlab-agent-demo-app
  labels:
    app: demo-app
spec:
  replicas: 2
  selector:
    matchLabels:
      app: demo-app
  template:
    metadata:
      labels:
        app: demo-app
    spec:
      containers:
        - name: demo-app
          image: your-dockerhub-user/your-image:latest
          ports:
            - containerPort: 8080
          resources:
            requests:
              memory: "128Mi"
              cpu: "100m"
            limits:
              memory: "256Mi"
              cpu: "200m"

---
apiVersion: v1
kind: Service
metadata:
  name: gitlab-agent-demo-service
spec:
  type: LoadBalancer
  selector:
    app: demo-app
  ports:
    - protocol: TCP
      port: 80
      targetPort: 8080
```

### 4.4 Configure CI/CD Variables

In GitLab, go to **Settings > CI/CD > Variables**:

| Key | Value | Protected | Masked |
|-----|-------|-----------|--------|
| `AWS_ACCESS_KEY_ID` | Your AWS access key | Yes | Yes |
| `AWS_SECRET_ACCESS_KEY` | Your AWS secret key | Yes | Yes |
| `AWS_DEFAULT_REGION` | `us-east-2` | No | No |

---

## 5. Deployment Workflow

### 5.1 Set Up Runner

1. Go to **Settings > CI/CD > Runners**
2. Click **New project runner**
3. Configure:
   - Description: `ec2-runner`
   - Tags: `ec2-runner`
4. Register runner on your EC2 instance

### 5.2 Trigger Deployment

```bash
# From your local machine
git add .
git commit -m "Add Kubernetes deployment configuration"
git push origin main
```

### 5.3 Monitor Pipeline

1. Go to **Build > Pipelines**
2. Click on the running pipeline
3. Monitor job logs

---

## 6. Verification

### 6.1 Verify Agent Connection

In GitLab:
1. Go to **Operate > Kubernetes clusters**
2. Agent status should show **Connected**

### 6.2 Verify Deployment

From additional server:

```bash
# Check deployments
kubectl get deployments

# Check pods
kubectl get pods

# Check services
kubectl get services
```

### 6.3 Access Application

1. Get LoadBalancer DNS:
```bash
kubectl get service gitlab-agent-demo-service
```

2. Copy the `EXTERNAL-IP`
3. Open in browser: `http://<EXTERNAL-IP>`

### 6.4 Verify in AWS Console

1. Go to **EC2 > Load Balancers**
2. Find your load balancer
3. Check target instances are healthy

---

## Common Commands Reference

### kubectl Commands

```bash
# Get cluster info
kubectl cluster-info

# Get all resources
kubectl get all

# Get pods with namespace
kubectl get pods -n gitlab-agent-agent-new

# Describe pod
kubectl describe pod <pod-name>

# Get pod logs
kubectl logs <pod-name>

# Apply manifest
kubectl apply -f application.yml

# Delete resources
kubectl delete -f application.yml

# Use specific context
kubectl config use-context <context-name>

# List contexts
kubectl config get-contexts
```

### Helm Commands

```bash
# List releases
helm list -n gitlab-agent-agent-new

# Get release status
helm status agent-new -n gitlab-agent-agent-new

# Uninstall release
helm uninstall agent-new -n gitlab-agent-agent-new

# Upgrade release
helm upgrade agent-new gitlab/gitlab-agent \
  --namespace gitlab-agent-agent-new \
  --set image.tag=v17.x.x \
  --set config.token=YOUR_TOKEN
```

### AWS CLI Commands

```bash
# Update kubeconfig
aws eks update-kubeconfig --name gitlab-agent-test --region us-east-2

# List clusters
aws eks list-clusters --region us-east-2

# Describe cluster
aws eks describe-cluster --name gitlab-agent-test --region us-east-2
```

---

## Cleanup

### Remove Agent

```bash
helm uninstall agent-new -n gitlab-agent-agent-new
kubectl delete namespace gitlab-agent-agent-new
```

### Remove Application

```bash
kubectl delete -f application.yml
```

### Delete EKS Cluster

1. Delete node groups first
2. Then delete the cluster

### Terminate EC2 Instances

1. Go to EC2 Console
2. Select instances
3. Instance state > Terminate

---

## Next Steps

- Explore [GitOps workflows](https://docs.gitlab.com/ee/user/clusters/agent/gitops.html)
- Set up [multiple environments](https://docs.gitlab.com/ee/user/clusters/agent/ci_cd_workflow.html)
- Configure [agent observability](https://docs.gitlab.com/ee/user/clusters/agent/troubleshooting.html)
- Implement [security policies](https://docs.gitlab.com/ee/user/clusters/agent/vulnerabilities.html)
