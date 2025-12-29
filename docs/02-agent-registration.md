# Agent Registration Guide

This guide covers registering a GitLab Kubernetes Agent in your GitLab project.

## Overview

Agent registration creates a secure connection between GitLab and your Kubernetes cluster. The process generates a unique token that the agent uses for authentication.

## Prerequisites

- GitLab project created (see [Infrastructure Setup](01-infrastructure-setup.md))
- Access to GitLab with at least Maintainer role

## Registration Steps

### Step 1: Navigate to Kubernetes Clusters

1. Open your GitLab project
2. Go to **Operate** → **Kubernetes clusters**
3. You'll see "No agents" initially

![Kubernetes Clusters Menu](https://docs.gitlab.com/ee/user/clusters/agent/img/kubernetes_clusters_menu.png)

### Step 2: Connect a Cluster

1. Click **Connect a cluster** (or **Connect a cluster with agent**)
2. The agent configuration dialog opens

### Step 3: Name Your Agent

1. Enter agent name: `agent-new`
   - Use lowercase letters, numbers, and hyphens
   - This name will be used in file paths and configurations
   - Examples: `production-agent`, `dev-cluster`, `agent-new`

2. Click **Register**

### Step 4: Save the Registration Command

**IMPORTANT**: Copy and save the displayed Helm command. It contains your unique token!

Example output:
```bash
helm upgrade --install agent-new gitlab/gitlab-agent \
  --namespace gitlab-agent-agent-new \
  --create-namespace \
  --set image.tag=v17.3.0 \
  --set config.token=glagent-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx \
  --set config.kasAddress=wss://kas.gitlab.com
```

Key components:
- `agent-new` - Your agent name
- `gitlab-agent-agent-new` - Namespace for agent pods
- `image.tag` - Agent version (may need updating)
- `config.token` - **SECRET** - Unique authentication token
- `config.kasAddress` - GitLab Agent Server address

### Step 5: Note the Agent Token

The token format: `glagent-xxxxxxxxxxxxxxxxxxxxxxxxxxxx`

**Security Notes**:
- This token is shown only once
- Store it securely (password manager, secrets vault)
- If lost, you must delete and re-register the agent
- Never commit the token to version control

## Agent States

After registration, the agent can be in several states:

| State | Description |
|-------|-------------|
| Never connected | Agent registered but not installed |
| Connected | Agent is running and communicating |
| Not connected | Agent was connected but lost connection |

## Viewing Registered Agents

1. Go to **Operate** → **Kubernetes clusters**
2. Registered agents are listed with status

## Managing Agents

### View Agent Details

Click on an agent to see:
- Connection status
- Configuration file status
- Last connection time

### Delete Agent

1. Go to **Operate** → **Kubernetes clusters**
2. Click the agent name
3. Click **Delete agent** (or use gear icon)
4. Confirm deletion

> **Warning**: Deleting an agent removes it from GitLab. You must reinstall the agent in the cluster or delete the agent resources.

### Regenerate Token

If you lose the token:
1. Delete the existing agent
2. Re-register with the same name
3. Reinstall with the new token

## Multiple Agents

You can register multiple agents for different clusters:

```
project/
├── .gitlab/
│   └── agents/
│       ├── production-agent/
│       │   └── config.yaml
│       ├── staging-agent/
│       │   └── config.yaml
│       └── dev-agent/
│           └── config.yaml
```

Each agent:
- Has its own namespace in the cluster
- Uses a unique token
- Can have different configurations

## Self-Hosted GitLab

For self-hosted GitLab instances, the KAS address differs:

```bash
# GitLab.com
--set config.kasAddress=wss://kas.gitlab.com

# Self-hosted (example)
--set config.kasAddress=wss://kas.gitlab.example.com
```

Check your GitLab admin settings for the correct KAS address.

## Troubleshooting Registration

### Agent Not Appearing

1. Refresh the page
2. Check you're in the correct project
3. Verify you have Maintainer permissions

### Token Lost

1. Delete the agent from GitLab
2. Re-register with the same name
3. Update the installation with new token

### Registration Fails

Check:
- GitLab is accessible
- You have Maintainer or higher role
- Project is not archived

## Registration Checklist

- [ ] Navigate to Operate → Kubernetes clusters
- [ ] Click "Connect a cluster"
- [ ] Enter agent name (e.g., `agent-new`)
- [ ] Click Register
- [ ] **COPY AND SAVE the Helm command with token**
- [ ] Note the agent version (image.tag)
- [ ] Verify agent appears in the list

## Next Steps

After registration:
1. [Install the agent in your cluster](03-agent-installation.md)
2. [Create the agent configuration file](03-agent-installation.md#configuration-file)
3. [Configure deployment workflow](04-deployment-workflow.md)

## Reference

- [GitLab Agent Documentation](https://docs.gitlab.com/ee/user/clusters/agent/)
- [Agent Registration Guide](https://docs.gitlab.com/ee/user/clusters/agent/install/)
- [KAS Configuration](https://docs.gitlab.com/ee/administration/clusters/kas.html)
