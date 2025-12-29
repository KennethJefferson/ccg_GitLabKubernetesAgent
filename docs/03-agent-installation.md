# Agent Installation Guide

This guide covers installing the GitLab Kubernetes Agent in your EKS cluster.

## Overview

The GitLab Agent runs as pods in your Kubernetes cluster, establishing a secure connection back to GitLab. Installation is done via Helm.

## Prerequisites

- Agent registered in GitLab (see [Agent Registration](02-agent-registration.md))
- EKS cluster running with node group
- EC2 instance (additional server) with:
  - kubectl installed and configured
  - Helm 3 installed
  - AWS CLI configured

## Installation Steps

### Step 1: Connect to Additional Server

```bash
ssh -i your-key.pem ec2-user@<additional-server-ip>
```

### Step 2: Configure AWS and kubectl

```bash
# Configure AWS credentials
aws configure set aws_access_key_id YOUR_ACCESS_KEY
aws configure set aws_secret_access_key YOUR_SECRET_KEY
aws configure set region us-east-2

# Update kubeconfig for EKS
aws eks update-kubeconfig --name gitlab-agent-test --region us-east-2

# Verify cluster access
kubectl get nodes
```

Expected output:
```
NAME                             STATUS   ROLES    AGE   VERSION
ip-xxx-xxx-xxx-xxx.ec2.internal   Ready    <none>   1h    v1.30.0-eks-xxxxx
ip-xxx-xxx-xxx-xxx.ec2.internal   Ready    <none>   1h    v1.30.0-eks-xxxxx
```

### Step 3: Install Helm (if not already installed)

```bash
# Download and run Helm installer
curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3
chmod 700 get_helm.sh
./get_helm.sh

# Verify installation
helm version
```

### Step 4: Add GitLab Helm Repository

```bash
helm repo add gitlab https://charts.gitlab.io
helm repo update
```

### Step 5: Install the Agent

Use the command from registration, but verify the image tag:

```bash
# Check latest stable releases
# Visit: https://gitlab.com/gitlab-org/cluster-integration/gitlab-agent/-/releases

# Install with stable version
helm upgrade --install agent-new gitlab/gitlab-agent \
  --namespace gitlab-agent-agent-new \
  --create-namespace \
  --set image.tag=v17.1.0-rc6 \
  --set config.token=glagent-YOUR_TOKEN_HERE \
  --set config.kasAddress=wss://kas.gitlab.com
```

### Step 6: Verify Installation

```bash
# Check pods in agent namespace
kubectl get pods -n gitlab-agent-agent-new

# Expected output (after image pull)
NAME                                          READY   STATUS    RESTARTS   AGE
agent-new-gitlab-agent-xxxxxxxxxx-xxxxx       1/1     Running   0          2m
```

## Handling Image Pull Errors

If you see `ImagePullBackOff` or `ErrImagePull`:

### Problem
GitLab may provide a version tag that doesn't exist yet.

### Solution

1. Check the [GitLab Agent Releases](https://gitlab.com/gitlab-org/cluster-integration/gitlab-agent/-/releases)
2. Find a stable version (released 1+ week ago)
3. Reinstall with correct tag:

```bash
# Upgrade with correct image tag
helm upgrade --install agent-new gitlab/gitlab-agent \
  --namespace gitlab-agent-agent-new \
  --set image.tag=v17.1.0-rc6 \
  --set config.token=glagent-YOUR_TOKEN_HERE \
  --set config.kasAddress=wss://kas.gitlab.com
```

### Version Compatibility

| GitLab Version | Recommended Agent |
|----------------|-------------------|
| 17.3.x | v17.1.0-rc6 or later stable |
| 17.2.x | v17.2.x stable |
| 17.1.x | v17.1.x stable |

## Configuration File

### Step 7: Create Agent Configuration

In your GitLab repository, create the configuration file:

**Path**: `.gitlab/agents/agent-new/config.yaml`

```yaml
ci_access:
  projects:
    - id: your-group/gitlab-agent-test
```

### Directory Structure

```
your-project/
├── .gitlab/
│   └── agents/
│       └── agent-new/        # Must match agent name
│           └── config.yaml
├── .gitlab-ci.yml
├── application.yml
└── ...
```

### Configuration Options

#### Basic CI Access

```yaml
ci_access:
  projects:
    - id: your-group/your-project
```

#### Group Access

```yaml
ci_access:
  groups:
    - id: your-group
```

#### GitOps Mode

```yaml
gitops:
  manifest_projects:
    - id: your-group/your-project
      default_namespace: default
      paths:
        - glob: 'manifests/**/*.yaml'
```

### Step 8: Commit Configuration

```bash
# From your local machine or server
git add .gitlab/agents/agent-new/config.yaml
git commit -m "Add GitLab agent configuration"
git push origin main
```

### Step 9: Verify Connection

1. Go to GitLab → **Operate** → **Kubernetes clusters**
2. Agent status should show **Connected**

If not connected:
- Wait 1-2 minutes
- Refresh the page
- Check agent pod logs

## Verification Commands

```bash
# Check agent pods
kubectl get pods -n gitlab-agent-agent-new

# Check agent logs
kubectl logs -n gitlab-agent-agent-new -l app=gitlab-agent

# Describe deployment
kubectl describe deployment -n gitlab-agent-agent-new agent-new-gitlab-agent

# Check events
kubectl get events -n gitlab-agent-agent-new --sort-by='.lastTimestamp'
```

## Troubleshooting

### Agent Pod Not Starting

```bash
# Check pod status
kubectl describe pod -n gitlab-agent-agent-new -l app=gitlab-agent

# Common issues:
# - Image pull error: Update image.tag
# - Resource limits: Check node capacity
# - Network issues: Verify VPC/security groups
```

### Agent Not Connecting

1. Check the token is correct
2. Verify config.yaml path and format
3. Check project path matches exactly
4. Review agent logs for errors

```bash
kubectl logs -n gitlab-agent-agent-new -l app=gitlab-agent -f
```

### Configuration Not Applied

1. Ensure config.yaml is committed to main branch
2. Check file path is exactly `.gitlab/agents/{agent-name}/config.yaml`
3. Verify YAML syntax is valid
4. Wait a minute and refresh GitLab

## Uninstalling the Agent

```bash
# Uninstall via Helm
helm uninstall agent-new -n gitlab-agent-agent-new

# Delete namespace
kubectl delete namespace gitlab-agent-agent-new
```

## Installation Checklist

- [ ] Connect to additional server via SSH
- [ ] Configure AWS CLI and kubeconfig
- [ ] Verify cluster access with `kubectl get nodes`
- [ ] Install Helm (if needed)
- [ ] Add GitLab Helm repository
- [ ] Check for latest stable agent version
- [ ] Install agent with correct image tag
- [ ] Verify agent pods are Running
- [ ] Create `.gitlab/agents/agent-new/config.yaml`
- [ ] Commit and push configuration
- [ ] Verify "Connected" status in GitLab

## Next Steps

After successful installation:
1. [Configure Deployment Workflow](04-deployment-workflow.md)
2. Test deployment with your application
3. Set up CI/CD variables

## Reference

- [GitLab Agent Installation](https://docs.gitlab.com/ee/user/clusters/agent/install/)
- [Agent Configuration Reference](https://docs.gitlab.com/ee/user/clusters/agent/config/)
- [GitLab Agent Releases](https://gitlab.com/gitlab-org/cluster-integration/gitlab-agent/-/releases)
- [Troubleshooting Guide](https://docs.gitlab.com/ee/user/clusters/agent/troubleshooting.html)
