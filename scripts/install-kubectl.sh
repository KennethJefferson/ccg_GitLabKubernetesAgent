#!/bin/bash
# =============================================================================
# kubectl Installation Script for Linux (Amazon Linux 2 / EKS)
# =============================================================================
# This script installs kubectl for managing Kubernetes clusters
# Follows AWS EKS documentation

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== kubectl Installation Script ===${NC}"
echo ""

# Configuration
KUBECTL_VERSION="1.30.0"
RELEASE_DATE="2024-05-12"
PLATFORM="linux"
ARCH="amd64"

# Construct URLs
BASE_URL="https://s3.us-west-2.amazonaws.com/amazon-eks/${KUBECTL_VERSION}/${RELEASE_DATE}/bin/${PLATFORM}/${ARCH}"
KUBECTL_URL="${BASE_URL}/kubectl"
CHECKSUM_URL="${BASE_URL}/kubectl.sha256"

echo -e "${GREEN}Step 1: Downloading kubectl v${KUBECTL_VERSION}...${NC}"
curl -O "${KUBECTL_URL}"

echo ""
echo -e "${GREEN}Step 2: Downloading checksum file...${NC}"
curl -O "${CHECKSUM_URL}"

echo ""
echo -e "${GREEN}Step 3: Verifying checksum...${NC}"
if sha256sum -c kubectl.sha256; then
    echo -e "${GREEN}Checksum verification passed!${NC}"
else
    echo -e "${RED}Checksum verification failed!${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}Step 4: Alternative verification with OpenSSL...${NC}"
openssl sha1 -sha256 kubectl

echo ""
echo -e "${GREEN}Step 5: Making kubectl executable...${NC}"
chmod +x ./kubectl

echo ""
echo -e "${GREEN}Step 6: Moving to /usr/local/bin...${NC}"
sudo mv ./kubectl /usr/local/bin/kubectl

echo ""
echo -e "${GREEN}Step 7: Cleaning up...${NC}"
rm -f kubectl.sha256

echo ""
echo -e "${GREEN}Step 8: Verifying installation...${NC}"
kubectl version --client

echo ""
echo -e "${GREEN}=== kubectl Installation Complete! ===${NC}"
echo ""
echo "To configure kubectl for your EKS cluster, run:"
echo "  aws eks update-kubeconfig --name <cluster-name> --region <region>"
echo ""
