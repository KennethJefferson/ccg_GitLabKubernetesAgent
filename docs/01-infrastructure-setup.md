# Infrastructure Setup Guide

This guide covers the infrastructure requirements for the GitLab Kubernetes Agent project.

## Overview

The infrastructure consists of:
1. **GitLab Project** - Repository for code and CI/CD
2. **EKS Cluster** - Kubernetes cluster for deployments
3. **Additional Server** - EC2 instance for agent installation
4. **CI/CD Runner** - GitLab runner for pipeline execution

## Architecture Diagram

```
┌──────────────────────────────────────────────────────────────────┐
│                        AWS Cloud                                  │
│                                                                   │
│  ┌─────────────────┐    ┌─────────────────┐    ┌──────────────┐ │
│  │  EC2 Instance   │    │  EC2 Instance   │    │  EKS Cluster │ │
│  │  (Runner)       │    │  (Additional)   │    │              │ │
│  │                 │    │                 │    │  ┌────────┐  │ │
│  │  - GitLab Runner│    │  - kubectl      │    │  │ Agent  │  │ │
│  │  - kubectl      │    │  - Helm         │    │  │ Pods   │  │ │
│  │  - AWS CLI      │    │  - AWS CLI      │    │  └────────┘  │ │
│  └────────┬────────┘    └────────┬────────┘    │              │ │
│           │                      │              │  ┌────────┐  │ │
│           │                      └──────────────┼──│  App   │  │ │
│           │                                     │  │  Pods  │  │ │
│           │                                     │  └────────┘  │ │
│           │                                     │              │ │
│           │                                     │  ┌────────┐  │ │
│           └─────────────────────────────────────┼──│  LB    │  │ │
│                                                 │  └────────┘  │ │
│                                                 └──────────────┘ │
└──────────────────────────────────────────────────────────────────┘
                              │
                              │ Secure Channel
                              │
┌─────────────────────────────┴────────────────────────────────────┐
│                        GitLab                                     │
│  ┌───────────────┐  ┌───────────────┐  ┌─────────────────────┐  │
│  │   Repository  │  │   Pipelines   │  │   Kubernetes UI    │  │
│  └───────────────┘  └───────────────┘  └─────────────────────┘  │
└──────────────────────────────────────────────────────────────────┘
```

## 1. GitLab Project Setup

### Create New Project

1. Log in to GitLab (gitlab.com or self-hosted)
2. Click **New Project** → **Create blank project**
3. Configure:
   - **Project name**: `gitlab-agent-test`
   - **Visibility**: Public (or Private)
   - **Initialize with README**: No
4. Click **Create project**

### Configure Branch Protection

For initial setup, unprotect the main branch:

1. Go to **Settings** → **Repository**
2. Expand **Protected branches**
3. Find `main` branch
4. Click **Unprotect**

> **Note**: Re-enable protection after initial setup for production use.

### Push Initial Code

```bash
# Clone the empty repository
git clone https://gitlab.com/your-group/gitlab-agent-test.git
cd gitlab-agent-test

# Add project files
cp -r /path/to/project-files/* .

# Initialize and push
git init
git add .
git commit -m "Initial project files"
git branch -M main
git remote add origin https://gitlab.com/your-group/gitlab-agent-test.git
git push -u origin main
```

## 2. AWS EKS Cluster Setup

### Prerequisites

- AWS Account with appropriate permissions
- AWS CLI configured locally (for verification)

### Create EKS Cluster via Console

1. Navigate to **AWS Console** → **EKS** → **Clusters**
2. Click **Create cluster**

#### Cluster Configuration

| Setting | Value |
|---------|-------|
| Name | `gitlab-agent-test` |
| Kubernetes version | `1.30` |
| Cluster service role | Select or create EKS role |
| Secrets encryption | Optional |

#### Networking Configuration

| Setting | Value |
|---------|-------|
| VPC | Default VPC |
| Subnets | Select 2+ subnets (different AZs) |
| Security groups | Default security group |
| Cluster endpoint access | Public and private |

#### Add-ons

Keep default add-ons:
- Amazon VPC CNI
- CoreDNS
- kube-proxy

3. Click **Create** (takes 10-15 minutes)

### Create Node Group

After cluster is active:

1. Go to cluster → **Compute** → **Add node group**
2. Configure:

| Setting | Value |
|---------|-------|
| Name | `gitlab-agent-nodes` |
| Node IAM role | Select or create |
| Instance types | `t3.medium` |
| Disk size | 20 GB |
| Scaling: Desired | 2 |
| Scaling: Minimum | 1 |
| Scaling: Maximum | 4 |

3. Click **Create**

### Create via CLI (Alternative)

```bash
# Create cluster
aws eks create-cluster \
  --name gitlab-agent-test \
  --role-arn arn:aws:iam::ACCOUNT_ID:role/EKSClusterRole \
  --resources-vpc-config subnetIds=subnet-xxx,subnet-yyy,securityGroupIds=sg-xxx \
  --kubernetes-version 1.30

# Wait for cluster to be active
aws eks wait cluster-active --name gitlab-agent-test

# Create node group
aws eks create-nodegroup \
  --cluster-name gitlab-agent-test \
  --nodegroup-name gitlab-agent-nodes \
  --scaling-config minSize=1,maxSize=4,desiredSize=2 \
  --instance-types t3.medium \
  --node-role arn:aws:iam::ACCOUNT_ID:role/EKSNodeRole \
  --subnets subnet-xxx subnet-yyy
```

## 3. Additional Server Setup

This server is used for installing the GitLab Agent into the cluster.

### Launch EC2 Instance

1. Navigate to **EC2** → **Launch instance**
2. Configure:

| Setting | Value |
|---------|-------|
| Name | `additional-server` |
| AMI | Amazon Linux 2023 |
| Instance type | `t3.medium` |
| Key pair | Select or create |
| Security group | Default (or allow SSH) |
| Storage | 50 GB |
| Purchasing option | Spot (optional, for cost savings) |

3. Click **Launch instance**

### Connect and Configure

```bash
# Connect via SSH
ssh -i your-key.pem ec2-user@<instance-ip>

# Update system
sudo yum update -y

# Install kubectl
./scripts/install-kubectl.sh

# Install Helm
./scripts/install-helm.sh

# Configure AWS
./scripts/configure-aws.sh
```

## 4. CI/CD Runner Setup

### Launch Runner Instance

1. Navigate to **EC2** → **Launch instance**
2. Configure:

| Setting | Value |
|---------|-------|
| Name | `gitlab-runner` |
| AMI | Amazon Linux 2023 |
| Instance type | `t3.medium` |
| Key pair | Select or create |
| Storage | 15 GB |
| Purchasing option | Spot (optional) |

### Install GitLab Runner

```bash
# Connect to instance
ssh -i your-key.pem ec2-user@<runner-ip>

# Add GitLab Runner repository
curl -L "https://packages.gitlab.com/install/repositories/runner/gitlab-runner/script.rpm.sh" | sudo bash

# Install GitLab Runner
sudo yum install gitlab-runner -y

# Install kubectl (for deployment commands)
./scripts/install-kubectl.sh
```

### Register Runner

In GitLab:
1. Go to **Settings** → **CI/CD** → **Runners**
2. Click **New project runner**
3. Configure:
   - Tags: `ec2-runner`
   - Description: `EC2 Runner`
4. Copy registration token

On the runner instance:
```bash
sudo gitlab-runner register \
  --url "https://gitlab.com/" \
  --registration-token "YOUR_TOKEN" \
  --executor "shell" \
  --description "ec2-runner" \
  --tag-list "ec2-runner"
```

### Verify Runner

1. Check runner status:
```bash
sudo gitlab-runner status
```

2. In GitLab, go to **Settings** → **CI/CD** → **Runners**
3. Runner should show as **Online**

## 5. IAM Configuration

### EKS Cluster Role

Create role with policies:
- `AmazonEKSClusterPolicy`

### EKS Node Role

Create role with policies:
- `AmazonEKSWorkerNodePolicy`
- `AmazonEKS_CNI_Policy`
- `AmazonEC2ContainerRegistryReadOnly`

### CI/CD User

Create IAM user for CI/CD with policies:
- `AmazonEKSClusterPolicy` (or custom policy for cluster access)

Create access keys for CI/CD variables.

## 6. GitLab CI/CD Variables

Configure in **Settings** → **CI/CD** → **Variables**:

| Variable | Value | Protected | Masked |
|----------|-------|-----------|--------|
| `AWS_ACCESS_KEY_ID` | Your access key | Yes | Yes |
| `AWS_SECRET_ACCESS_KEY` | Your secret key | Yes | Yes |
| `AWS_DEFAULT_REGION` | `us-east-2` | No | No |

## Verification Checklist

- [ ] GitLab project created and accessible
- [ ] EKS cluster is Active
- [ ] Node group is Active with healthy nodes
- [ ] Additional server is running and accessible
- [ ] kubectl configured and can access cluster
- [ ] Helm installed on additional server
- [ ] GitLab Runner registered and online
- [ ] CI/CD variables configured

## Cost Considerations

| Resource | Estimated Monthly Cost |
|----------|----------------------|
| EKS Cluster | ~$72 (control plane) |
| 2x t3.medium nodes | ~$60 |
| t3.medium additional server | ~$30 |
| t3.medium runner | ~$30 |
| Load Balancer | ~$20 |
| **Total** | **~$212/month** |

**Tips to reduce costs**:
- Use Spot instances for runner and additional server
- Scale down when not in use
- Use smaller instance types for learning

## Next Steps

Once infrastructure is ready:
1. [Register GitLab Agent](02-agent-registration.md)
2. [Install GitLab Agent](03-agent-installation.md)
3. [Configure Deployment Workflow](04-deployment-workflow.md)
