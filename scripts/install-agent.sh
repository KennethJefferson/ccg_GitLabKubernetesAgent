#!/bin/bash
# =============================================================================
# GitLab Kubernetes Agent Installation Script
# =============================================================================
# This script helps install the GitLab Kubernetes Agent using Helm
# Run this after registering your agent in GitLab

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== GitLab Kubernetes Agent Installation ===${NC}"
echo ""

# =============================================================================
# Configuration - UPDATE THESE VALUES
# =============================================================================
AGENT_NAME="${AGENT_NAME:-agent-new}"
AGENT_TOKEN="${AGENT_TOKEN:-}"
AGENT_IMAGE_TAG="${AGENT_IMAGE_TAG:-v17.1.0-rc6}"
KAS_ADDRESS="${KAS_ADDRESS:-wss://kas.gitlab.com}"

# =============================================================================
# Validation
# =============================================================================
if [ -z "$AGENT_TOKEN" ]; then
    echo -e "${RED}Error: AGENT_TOKEN is required!${NC}"
    echo ""
    echo "Usage:"
    echo "  AGENT_TOKEN=glagent-xxx ./install-agent.sh"
    echo ""
    echo "Or export the variable:"
    echo "  export AGENT_TOKEN=glagent-xxx"
    echo "  ./install-agent.sh"
    echo ""
    echo "You can get the token from GitLab:"
    echo "  1. Go to your project > Operate > Kubernetes clusters"
    echo "  2. Click 'Connect a cluster'"
    echo "  3. Enter agent name and click 'Register'"
    echo "  4. Copy the token from the displayed command"
    exit 1
fi

# =============================================================================
# Pre-flight Checks
# =============================================================================
echo -e "${GREEN}Step 1: Running pre-flight checks...${NC}"

# Check helm
if ! command -v helm &> /dev/null; then
    echo -e "${RED}Error: Helm is not installed. Run install-helm.sh first.${NC}"
    exit 1
fi
echo "  ✓ Helm is installed: $(helm version --short)"

# Check kubectl
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}Error: kubectl is not installed. Run install-kubectl.sh first.${NC}"
    exit 1
fi
echo "  ✓ kubectl is installed: $(kubectl version --client --short 2>/dev/null || kubectl version --client)"

# Check cluster connectivity
if ! kubectl cluster-info &> /dev/null; then
    echo -e "${YELLOW}Warning: Cannot connect to Kubernetes cluster.${NC}"
    echo "Make sure your kubeconfig is configured correctly."
    echo "For EKS: aws eks update-kubeconfig --name <cluster-name> --region <region>"
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi
echo "  ✓ Kubernetes cluster is accessible"

echo ""

# =============================================================================
# Add GitLab Helm Repository
# =============================================================================
echo -e "${GREEN}Step 2: Adding GitLab Helm repository...${NC}"
helm repo add gitlab https://charts.gitlab.io 2>/dev/null || true
helm repo update
echo "  ✓ GitLab Helm repository added"
echo ""

# =============================================================================
# Install Agent
# =============================================================================
NAMESPACE="gitlab-agent-${AGENT_NAME}"

echo -e "${GREEN}Step 3: Installing GitLab Agent...${NC}"
echo "  Agent Name: ${AGENT_NAME}"
echo "  Namespace: ${NAMESPACE}"
echo "  Image Tag: ${AGENT_IMAGE_TAG}"
echo "  KAS Address: ${KAS_ADDRESS}"
echo ""

helm upgrade --install "${AGENT_NAME}" gitlab/gitlab-agent \
    --namespace "${NAMESPACE}" \
    --create-namespace \
    --set image.tag="${AGENT_IMAGE_TAG}" \
    --set config.token="${AGENT_TOKEN}" \
    --set config.kasAddress="${KAS_ADDRESS}"

echo ""
echo -e "${GREEN}Step 4: Waiting for agent pod to be ready...${NC}"
kubectl wait --for=condition=ready pod \
    -l app=gitlab-agent \
    -n "${NAMESPACE}" \
    --timeout=120s 2>/dev/null || {
    echo -e "${YELLOW}Pod is starting. Checking status...${NC}"
}

echo ""
echo -e "${GREEN}Step 5: Checking agent status...${NC}"
kubectl get pods -n "${NAMESPACE}"

echo ""
echo -e "${GREEN}=== Installation Complete! ===${NC}"
echo ""
echo -e "${BLUE}Next Steps:${NC}"
echo "1. Create agent configuration file in your repository:"
echo "   Path: .gitlab/agents/${AGENT_NAME}/config.yaml"
echo ""
echo "2. Add the following content to config.yaml:"
echo "   ci_access:"
echo "     projects:"
echo "       - id: your-group/your-project"
echo ""
echo "3. Commit and push the configuration"
echo ""
echo "4. Verify connection in GitLab:"
echo "   Go to Operate > Kubernetes clusters"
echo "   Agent should show 'Connected'"
echo ""

# =============================================================================
# Troubleshooting Commands
# =============================================================================
echo -e "${BLUE}Useful Commands:${NC}"
echo "  # Check agent logs"
echo "  kubectl logs -n ${NAMESPACE} -l app=gitlab-agent -f"
echo ""
echo "  # Check agent pods"
echo "  kubectl get pods -n ${NAMESPACE}"
echo ""
echo "  # Describe agent deployment"
echo "  kubectl describe deployment -n ${NAMESPACE}"
echo ""
echo "  # Uninstall agent"
echo "  helm uninstall ${AGENT_NAME} -n ${NAMESPACE}"
echo "  kubectl delete namespace ${NAMESPACE}"
echo ""
