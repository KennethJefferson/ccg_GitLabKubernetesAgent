#!/bin/bash
# =============================================================================
# Helm 3 Installation Script for Linux
# =============================================================================
# This script installs Helm 3 for managing Kubernetes packages
# Used for installing the GitLab Kubernetes Agent

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== Helm 3 Installation Script ===${NC}"
echo ""

# Method 1: Using the official installation script (Recommended)
echo -e "${GREEN}Method 1: Using Official Installation Script${NC}"
echo ""

echo -e "${GREEN}Step 1: Downloading Helm installation script...${NC}"
curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3

echo ""
echo -e "${GREEN}Step 2: Making script executable...${NC}"
chmod 700 get_helm.sh

echo ""
echo -e "${GREEN}Step 3: Running installation script...${NC}"
./get_helm.sh

echo ""
echo -e "${GREEN}Step 4: Cleaning up...${NC}"
rm -f get_helm.sh

echo ""
echo -e "${GREEN}Step 5: Verifying installation...${NC}"
helm version

echo ""
echo -e "${GREEN}=== Helm Installation Complete! ===${NC}"
echo ""
echo "Next steps:"
echo "  1. Add GitLab Helm repository:"
echo "     helm repo add gitlab https://charts.gitlab.io"
echo ""
echo "  2. Update repositories:"
echo "     helm repo update"
echo ""
echo "  3. Install GitLab Agent:"
echo "     helm upgrade --install agent-name gitlab/gitlab-agent \\"
echo "       --namespace gitlab-agent-agent-name \\"
echo "       --create-namespace \\"
echo "       --set image.tag=v17.x.x \\"
echo "       --set config.token=YOUR_TOKEN \\"
echo "       --set config.kasAddress=wss://kas.gitlab.com"
echo ""

# =============================================================================
# Alternative Method: Manual Binary Installation
# =============================================================================
# Uncomment below if the script method doesn't work

# HELM_VERSION="v3.14.0"
# PLATFORM="linux"
# ARCH="amd64"
#
# echo "Downloading Helm ${HELM_VERSION}..."
# curl -LO "https://get.helm.sh/helm-${HELM_VERSION}-${PLATFORM}-${ARCH}.tar.gz"
#
# echo "Extracting..."
# tar -zxvf "helm-${HELM_VERSION}-${PLATFORM}-${ARCH}.tar.gz"
#
# echo "Installing..."
# sudo mv "${PLATFORM}-${ARCH}/helm" /usr/local/bin/helm
#
# echo "Cleaning up..."
# rm -rf "${PLATFORM}-${ARCH}" "helm-${HELM_VERSION}-${PLATFORM}-${ARCH}.tar.gz"
#
# echo "Verifying..."
# helm version
