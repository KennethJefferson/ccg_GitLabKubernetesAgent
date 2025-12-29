# CLAUDE.md - GitLab Kubernetes Agent Project

## Project Overview

This project demonstrates GitLab Kubernetes Agent setup for secure cluster integration. It provides configurations, scripts, and documentation for implementing a GitOps-based deployment workflow.

## Key Components

### Configuration Files

- `.gitlab-ci.yml` - CI/CD pipeline with AWS configuration and kubectl deployment
- `.gitlab/agents/agent-new/config.yaml` - Agent authorization configuration
- `application.yml` - Kubernetes deployment and service manifests

### Scripts

- `scripts/install-kubectl.sh` - Installs kubectl on Linux
- `scripts/install-helm.sh` - Installs Helm 3
- `scripts/install-agent.sh` - Helper for GitLab agent installation
- `scripts/configure-aws.sh` - AWS CLI configuration helper

## Important Patterns

### KUBE_CONTEXT Variable

The context format is: `{group}/{project}:{agent-name}`

Example:
```yaml
variables:
  KUBE_CONTEXT: devops-engine/gitlab-agent-test:agent-new
```

### Agent Configuration Path

Agent config MUST be at: `.gitlab/agents/{agent-name}/config.yaml`

### CI Access Configuration

```yaml
ci_access:
  projects:
    - id: group/project-name
```

## Common Issues

### Image Pull Error

If agent pods show `ImagePullBackOff`:
1. Check GitLab Agent releases page
2. Use a stable version (1 week old recommended)
3. Update helm install with correct `--set image.tag=v17.x.x`

### Agent Not Connected

1. Verify `config.yaml` exists at correct path
2. Check project path matches in config
3. Ensure token hasn't expired
4. Verify agent pods are running

### Pipeline Deployment Fails

1. Check `KUBE_CONTEXT` variable format
2. Verify AWS credentials are set
3. Ensure runner has kubectl installed
4. Check agent is connected in GitLab UI

## File Modifications

When modifying files:

1. **`.gitlab-ci.yml`**: Update `KUBE_CONTEXT` with actual project path
2. **`config.yaml`**: Update project `id` with actual path
3. **`application.yml`**: Update image name to actual Docker image
4. **Scripts**: May need adjustment for different regions/versions

## Testing Changes

1. Push changes to GitLab
2. Monitor pipeline in Build > Pipelines
3. Check agent status in Operate > Kubernetes clusters
4. Verify pods with `kubectl get pods`

## Do Not

- Store kubeconfig files in repository
- Hardcode credentials in any files
- Use untested agent image versions
- Skip branch protection removal for initial setup

## Quick Commands

```bash
# Check agent pods
kubectl get pods -n gitlab-agent-agent-new

# Check agent logs
kubectl logs -n gitlab-agent-agent-new -l app=gitlab-agent

# Verify context
kubectl config get-contexts

# Test deployment manually
kubectl apply -f application.yml

# Rollback deployment
kubectl rollout undo deployment/gitlab-agent-demo-app
```
