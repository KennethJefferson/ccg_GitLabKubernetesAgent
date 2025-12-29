# GitLab Kubernetes Agent Project

A comprehensive project demonstrating GitLab Kubernetes Agent setup for secure cluster integration. This project covers agent installation, registration, configuration, and deployment using GitOps workflows without storing kubeconfig files.

## Overview

The GitLab Kubernetes Agent provides a secure way to connect Kubernetes clusters to GitLab without exposing kubeconfig files. This is a significant security improvement over traditional methods that required storing cluster credentials.

### Key Benefits

- **Enhanced Security**: Pull-based approach reduces risk of external cluster access
- **No Kubeconfig Storage**: Agent handles authentication securely
- **GitOps Workflow**: Synchronize git repository with Kubernetes cluster
- **Real-time Updates**: Agent sends continuous cluster status to GitLab
- **Multi-Environment Support**: Manage dev, test, and prod environments easily
- **Centralized Management**: Control multiple clusters from GitLab

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         GitLab Server                            │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────────┐ │
│  │   Project   │  │  CI/CD      │  │  Kubernetes Clusters    │ │
│  │  Repository │  │  Pipelines  │  │  Dashboard (Operate)    │ │
│  └─────────────┘  └─────────────┘  └─────────────────────────┘ │
│         │                │                      │               │
│         └────────────────┼──────────────────────┘               │
│                          │                                       │
│                    Agent Server                                  │
│              (Secure Communication)                              │
└──────────────────────────┬──────────────────────────────────────┘
                           │
                           │ Secure Channel (Pull-based)
                           │
┌──────────────────────────┴──────────────────────────────────────┐
│                    Kubernetes Cluster                            │
│  ┌─────────────────────────────────────────────────────────────┐│
│  │                  gitlab-agent Namespace                      ││
│  │  ┌─────────────────────────────────────────────────────────┐││
│  │  │              GitLab Agent Pod                           │││
│  │  │  - Communicates with GitLab Server                      │││
│  │  │  - Pulls configurations from repository                 │││
│  │  │  - Applies manifests to cluster                        │││
│  │  │  - Reports cluster status                              │││
│  │  └─────────────────────────────────────────────────────────┘││
│  └─────────────────────────────────────────────────────────────┘│
│                                                                  │
│  ┌─────────────────────────────────────────────────────────────┐│
│  │                  Application Namespace                       ││
│  │  ┌───────────────┐  ┌───────────────┐  ┌─────────────────┐ ││
│  │  │  Deployment   │  │    Service    │  │  LoadBalancer   │ ││
│  │  └───────────────┘  └───────────────┘  └─────────────────┘ ││
│  └─────────────────────────────────────────────────────────────┘│
└──────────────────────────────────────────────────────────────────┘
```

## Prerequisites

- GitLab account (GitLab.com or self-hosted)
- AWS Account with EKS access
- kubectl installed
- Helm 3.x installed
- AWS CLI configured
- EC2 instance for agent installation (t3.medium recommended)

## Project Structure

```
Project_GitLabKubernetesAgent/
├── README.md                           # This file
├── USAGE.md                            # Detailed usage guide
├── CHANGELOG.md                        # Version history
├── CLAUDE.md                           # AI assistant instructions
├── .gitlab-ci.yml                      # CI/CD pipeline configuration
├── application.yml                     # Kubernetes deployment manifest
├── .gitlab/
│   └── agents/
│       └── agent-new/
│           └── config.yaml             # Agent configuration
├── scripts/
│   ├── install-kubectl.sh              # kubectl installation script
│   ├── install-helm.sh                 # Helm installation script
│   ├── install-agent.sh                # Agent installation script
│   └── configure-aws.sh                # AWS CLI configuration
└── docs/
    ├── 01-infrastructure-setup.md      # Infrastructure setup guide
    ├── 02-agent-registration.md        # Agent registration guide
    ├── 03-agent-installation.md        # Agent installation guide
    └── 04-deployment-workflow.md       # Deployment workflow guide
```

## Quick Start

### 1. Create GitLab Project

```bash
# Create a new project in GitLab
# Name: gitlab-agent-test
# Visibility: Public or Private
```

### 2. Set Up EKS Cluster

```bash
# Create EKS cluster via AWS Console or CLI
aws eks create-cluster \
  --name gitlab-agent-test \
  --role-arn arn:aws:iam::ACCOUNT_ID:role/EKSClusterRole \
  --resources-vpc-config subnetIds=subnet-xxx,subnet-yyy,securityGroupIds=sg-xxx \
  --kubernetes-version 1.30
```

### 3. Install Prerequisites on Server

```bash
# Install kubectl
./scripts/install-kubectl.sh

# Install Helm
./scripts/install-helm.sh
```

### 4. Register and Install Agent

```bash
# Navigate to GitLab > Operate > Kubernetes clusters
# Click "Connect a cluster"
# Provide agent name (e.g., "agent-new")
# Copy the helm install command

# Install the agent (example)
helm upgrade --install agent-new gitlab/gitlab-agent \
  --namespace gitlab-agent-agent-new \
  --create-namespace \
  --set image.tag=v17.1.0-rc6 \
  --set config.token=YOUR_TOKEN \
  --set config.kasAddress=wss://kas.gitlab.com
```

### 5. Configure Agent Access

Create `.gitlab/agents/agent-new/config.yaml`:

```yaml
ci_access:
  projects:
    - id: your-group/your-project
```

### 6. Deploy Application

```bash
# Push code to GitLab
git add .
git commit -m "Add Kubernetes deployment"
git push origin main

# Pipeline will automatically deploy to cluster
```

## Environment Variables

Configure these in GitLab CI/CD Settings > Variables:

| Variable | Description | Protected | Masked |
|----------|-------------|-----------|--------|
| `AWS_ACCESS_KEY_ID` | AWS access key | Yes | Yes |
| `AWS_SECRET_ACCESS_KEY` | AWS secret key | Yes | Yes |
| `AWS_DEFAULT_REGION` | AWS region (e.g., us-east-2) | No | No |

## Tech Stack

- **GitLab Kubernetes Agent**: Secure cluster integration
- **Kubernetes**: Container orchestration
- **Helm**: Package manager for Kubernetes
- **AWS EKS**: Managed Kubernetes service
- **GitOps**: Git-based deployment workflow
- **YAML**: Configuration and manifest files

## Key Concepts

### Agent vs Traditional Integration

| Feature | Traditional (Kubeconfig) | GitLab Agent |
|---------|-------------------------|--------------|
| Security | Credentials stored in GitLab | No credentials stored |
| Connection | Push-based | Pull-based |
| Firewall | Cluster must be accessible | Agent initiates connection |
| Real-time | Manual sync | Continuous updates |

### Agent Components

1. **Agent Server**: Runs in your cluster, communicates with GitLab
2. **Configuration Repository**: Contains Kubernetes manifests
3. **Agent Configuration File**: Defines agent behavior and access

## Troubleshooting

### Common Issues

1. **Image Pull Error**
   - Check the agent image tag version
   - Use stable version from [GitLab Agent Releases](https://gitlab.com/gitlab-org/cluster-integration/gitlab-agent/-/releases)

2. **Agent Not Connected**
   - Verify config.yaml is properly formatted
   - Check project path is correct
   - Ensure token hasn't expired

3. **Deployment Fails**
   - Verify KUBE_CONTEXT variable is set correctly
   - Check AWS credentials are valid
   - Ensure kubectl can reach the cluster

## Resources

- [GitLab Kubernetes Agent Documentation](https://docs.gitlab.com/ee/user/clusters/agent/)
- [Agent Installation Guide](https://docs.gitlab.com/ee/user/clusters/agent/install/)
- [GitOps with GitLab](https://docs.gitlab.com/ee/user/clusters/agent/gitops.html)
- [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)

## License

This project is for educational purposes as part of the GitLab SPA course.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

---

**Note**: This project demonstrates GitLab Kubernetes Agent concepts from the course. Adapt the configurations to your specific environment and security requirements.
