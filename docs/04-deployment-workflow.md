# Deployment Workflow Guide

This guide covers deploying applications to Kubernetes using the GitLab Kubernetes Agent.

## Overview

With the GitLab Agent installed and configured, you can deploy applications without storing kubeconfig files. The agent provides the secure connection, and your CI/CD pipeline uses it via the `KUBE_CONTEXT` variable.

## Key Concept: KUBE_CONTEXT

The `KUBE_CONTEXT` variable tells kubectl which agent to use:

```
Format: {group}/{project}:{agent-name}
Example: devops-engine/gitlab-agent-test:agent-new
```

Components:
- `devops-engine` - GitLab group name
- `gitlab-agent-test` - Project name
- `agent-new` - Agent name (from registration)

## Setting Up the CI/CD Runner

### Prerequisites

Your CI/CD runner needs:
- kubectl installed
- AWS CLI installed (for EKS context)
- Tags matching your pipeline (`ec2-runner`)

### Install kubectl on Runner

```bash
# On the runner instance
curl -O https://s3.us-west-2.amazonaws.com/amazon-eks/1.30.0/2024-05-12/bin/linux/amd64/kubectl
chmod +x ./kubectl
sudo mv ./kubectl /usr/local/bin/kubectl
```

## Pipeline Configuration

### Basic Pipeline Structure

```yaml
variables:
  KUBE_CONTEXT: "your-group/gitlab-agent-test:agent-new"

stages:
  - configure
  - deploy

aws-configuration:
  stage: configure
  tags:
    - ec2-runner
  script:
    - aws configure set aws_access_key_id $AWS_ACCESS_KEY_ID
    - aws configure set aws_secret_access_key $AWS_SECRET_ACCESS_KEY
    - aws configure set region $AWS_DEFAULT_REGION

deploy:
  stage: deploy
  tags:
    - ec2-runner
  needs:
    - aws-configuration
  script:
    - kubectl config use-context $KUBE_CONTEXT
    - kubectl apply -f application.yml
```

### Key Points

1. **KUBE_CONTEXT**: Must match your project path and agent name exactly
2. **AWS Configuration**: Required for EKS access
3. **use-context**: Switches kubectl to use the GitLab Agent
4. **No kubeconfig storage**: The agent handles authentication

## CI/CD Variables

Configure in **Settings** → **CI/CD** → **Variables**:

| Variable | Description | Example |
|----------|-------------|---------|
| `AWS_ACCESS_KEY_ID` | AWS access key | `AKIAXXXXXXXXXXXXXXXX` |
| `AWS_SECRET_ACCESS_KEY` | AWS secret key | `xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx` |
| `AWS_DEFAULT_REGION` | AWS region | `us-east-2` |

Settings for each variable:
- **Protected**: Yes (for production)
- **Masked**: Yes (hides in logs)

## Deployment Manifest

### Sample Application Manifest

```yaml
# application.yml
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
          image: nginx:latest
          ports:
            - containerPort: 80
          resources:
            requests:
              memory: "64Mi"
              cpu: "50m"
            limits:
              memory: "128Mi"
              cpu: "100m"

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
    - port: 80
      targetPort: 80
```

## Deployment Process

### Step 1: Prepare Files

Ensure your repository has:
```
project/
├── .gitlab/
│   └── agents/
│       └── agent-new/
│           └── config.yaml
├── .gitlab-ci.yml
├── application.yml
└── ...
```

### Step 2: Push Changes

```bash
git add .
git commit -m "Add deployment configuration"
git push origin main
```

### Step 3: Monitor Pipeline

1. Go to **Build** → **Pipelines**
2. Click on the running pipeline
3. View job logs

### Step 4: Verify Deployment

From the additional server:

```bash
# Check deployments
kubectl get deployments

# Check pods
kubectl get pods

# Check services
kubectl get services

# Get LoadBalancer URL
kubectl get service gitlab-agent-demo-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

### Step 5: Access Application

1. Copy the LoadBalancer DNS/IP
2. Open in browser: `http://<EXTERNAL-IP>`
3. Verify application is running

## Advanced Pipeline Features

### Rolling Updates

```yaml
deploy:
  script:
    - kubectl config use-context $KUBE_CONTEXT
    - kubectl apply -f application.yml
    - kubectl rollout status deployment/gitlab-agent-demo-app --timeout=300s
```

### Deployment with Image Tags

```yaml
deploy:
  script:
    - kubectl config use-context $KUBE_CONTEXT
    - |
      if [ -n "$CI_COMMIT_TAG" ]; then
        sed -i "s|image:.*|image: $CI_REGISTRY_IMAGE:$CI_COMMIT_TAG|g" application.yml
      fi
    - kubectl apply -f application.yml
```

### Rollback

```yaml
rollback:
  stage: deploy
  script:
    - kubectl config use-context $KUBE_CONTEXT
    - kubectl rollout undo deployment/gitlab-agent-demo-app
  when: manual
```

### Scaling

```yaml
scale:
  stage: deploy
  script:
    - kubectl config use-context $KUBE_CONTEXT
    - kubectl scale deployment/gitlab-agent-demo-app --replicas=$REPLICAS
  variables:
    REPLICAS: "3"
  when: manual
```

## Workflow Diagram

```
┌─────────────────┐
│  Developer      │
│  pushes code    │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  GitLab CI/CD   │
│  triggered      │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Runner picks   │
│  up job         │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  AWS Configure  │
│  (credentials)  │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  kubectl uses   │
│  KUBE_CONTEXT   │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Agent provides │
│  cluster access │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Application    │
│  deployed       │
└─────────────────┘
```

## Why This Works Without Kubeconfig

Traditional method:
1. Store kubeconfig in GitLab variable
2. Configure kubectl with kubeconfig
3. Run kubectl commands

With GitLab Agent:
1. Agent is installed in cluster
2. Agent maintains secure connection to GitLab
3. CI/CD uses `kubectl config use-context $KUBE_CONTEXT`
4. kubectl routes commands through the agent
5. **No credentials stored in GitLab!**

## Security Benefits

| Aspect | Traditional | With Agent |
|--------|-------------|------------|
| Credentials | Stored in GitLab | Not stored |
| Connection | Push-based | Pull-based |
| Exposure | Kubeconfig visible | Token only |
| Rotation | Manual | Automatic |
| Audit | Limited | Full tracking |

## Troubleshooting

### Pipeline Fails at kubectl

1. Check `KUBE_CONTEXT` format
2. Verify agent is connected in GitLab
3. Check config.yaml has project access
4. Review agent pod logs

### Deployment Not Applied

```bash
# Check deployment status
kubectl describe deployment gitlab-agent-demo-app

# Check pod events
kubectl get events --sort-by='.lastTimestamp'
```

### LoadBalancer Pending

```bash
# Check service status
kubectl describe service gitlab-agent-demo-service

# AWS-specific: Check target groups
# - Go to EC2 > Load Balancers
# - Verify target instances are healthy
```

## Complete Example

### .gitlab-ci.yml

```yaml
variables:
  KUBE_CONTEXT: "devops-engine/gitlab-agent-test:agent-new"
  APP_NAME: "gitlab-agent-demo-app"

stages:
  - configure
  - deploy
  - verify

aws-configuration:
  stage: configure
  tags:
    - ec2-runner
  script:
    - aws configure set aws_access_key_id $AWS_ACCESS_KEY_ID
    - aws configure set aws_secret_access_key $AWS_SECRET_ACCESS_KEY
    - aws configure set region $AWS_DEFAULT_REGION

deploy:
  stage: deploy
  tags:
    - ec2-runner
  needs:
    - aws-configuration
  script:
    - kubectl config use-context $KUBE_CONTEXT
    - kubectl apply -f application.yml
    - kubectl rollout status deployment/$APP_NAME --timeout=300s
  rules:
    - if: $CI_COMMIT_BRANCH == "main"

verify:
  stage: verify
  tags:
    - ec2-runner
  needs:
    - deploy
  script:
    - kubectl config use-context $KUBE_CONTEXT
    - kubectl get deployment $APP_NAME
    - kubectl get pods -l app=demo-app
    - kubectl get service gitlab-agent-demo-service
```

## Deployment Checklist

- [ ] KUBE_CONTEXT variable set correctly
- [ ] CI/CD variables configured (AWS credentials)
- [ ] Runner has kubectl installed
- [ ] Agent is connected in GitLab
- [ ] config.yaml grants project access
- [ ] application.yml is valid
- [ ] Pipeline runs without errors
- [ ] Application accessible via LoadBalancer

## Next Steps

After successful deployment:
1. Set up multiple environments (dev, staging, prod)
2. Implement GitOps with automatic sync
3. Add monitoring and alerts
4. Configure RBAC for fine-grained access

## Reference

- [GitLab CI/CD Kubernetes](https://docs.gitlab.com/ee/user/clusters/agent/ci_cd_workflow.html)
- [kubectl Commands](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)
- [AWS EKS Best Practices](https://aws.github.io/aws-eks-best-practices/)
