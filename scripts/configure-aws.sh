#!/bin/bash
# =============================================================================
# AWS CLI Configuration Script for EKS
# =============================================================================
# This script configures AWS CLI and updates kubeconfig for EKS access

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== AWS Configuration for EKS ===${NC}"
echo ""

# =============================================================================
# Configuration - UPDATE THESE VALUES or use environment variables
# =============================================================================
AWS_ACCESS_KEY="${AWS_ACCESS_KEY_ID:-}"
AWS_SECRET_KEY="${AWS_SECRET_ACCESS_KEY:-}"
AWS_REGION="${AWS_DEFAULT_REGION:-us-east-2}"
EKS_CLUSTER_NAME="${EKS_CLUSTER_NAME:-gitlab-agent-test}"

# =============================================================================
# Validation
# =============================================================================
if [ -z "$AWS_ACCESS_KEY" ] || [ -z "$AWS_SECRET_KEY" ]; then
    echo -e "${YELLOW}AWS credentials not provided as environment variables.${NC}"
    echo "You can either:"
    echo "  1. Run: aws configure (interactive)"
    echo "  2. Set environment variables and re-run this script:"
    echo "     export AWS_ACCESS_KEY_ID=your-key"
    echo "     export AWS_SECRET_ACCESS_KEY=your-secret"
    echo "     export AWS_DEFAULT_REGION=us-east-2"
    echo "     export EKS_CLUSTER_NAME=your-cluster"
    echo ""

    read -p "Run 'aws configure' interactively? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        aws configure
    else
        echo "Exiting. Please configure AWS credentials."
        exit 1
    fi
else
    echo -e "${GREEN}Step 1: Configuring AWS credentials...${NC}"
    aws configure set aws_access_key_id "$AWS_ACCESS_KEY"
    aws configure set aws_secret_access_key "$AWS_SECRET_KEY"
    aws configure set region "$AWS_REGION"
    echo "  ✓ AWS credentials configured"
fi

echo ""

# =============================================================================
# Verify AWS Configuration
# =============================================================================
echo -e "${GREEN}Step 2: Verifying AWS configuration...${NC}"
if aws sts get-caller-identity &> /dev/null; then
    echo "  ✓ AWS credentials are valid"
    aws sts get-caller-identity
else
    echo -e "${RED}Error: AWS credentials are invalid or expired.${NC}"
    exit 1
fi

echo ""

# =============================================================================
# Check EKS Cluster
# =============================================================================
echo -e "${GREEN}Step 3: Checking EKS cluster availability...${NC}"

# List available clusters
echo "Available EKS clusters in ${AWS_REGION}:"
CLUSTERS=$(aws eks list-clusters --region "$AWS_REGION" --query 'clusters[]' --output text 2>/dev/null || echo "")

if [ -z "$CLUSTERS" ]; then
    echo -e "${YELLOW}  No EKS clusters found in ${AWS_REGION}${NC}"
    echo ""
    echo "To create a cluster:"
    echo "  1. Use AWS Console: EKS > Clusters > Create"
    echo "  2. Or use eksctl: eksctl create cluster --name ${EKS_CLUSTER_NAME} --region ${AWS_REGION}"
    exit 0
fi

echo "$CLUSTERS" | tr '\t' '\n' | while read cluster; do
    echo "  - $cluster"
done

echo ""

# =============================================================================
# Update kubeconfig
# =============================================================================
echo -e "${GREEN}Step 4: Updating kubeconfig for EKS cluster...${NC}"

# Check if specified cluster exists
if ! echo "$CLUSTERS" | grep -q "$EKS_CLUSTER_NAME"; then
    echo -e "${YELLOW}Warning: Cluster '${EKS_CLUSTER_NAME}' not found.${NC}"
    echo "Available clusters: $CLUSTERS"

    read -p "Enter cluster name to use: " EKS_CLUSTER_NAME
fi

echo "Updating kubeconfig for cluster: ${EKS_CLUSTER_NAME}"
aws eks update-kubeconfig --name "$EKS_CLUSTER_NAME" --region "$AWS_REGION"

echo ""
echo -e "${GREEN}Step 5: Verifying Kubernetes connectivity...${NC}"
kubectl cluster-info

echo ""
echo -e "${GREEN}=== AWS Configuration Complete! ===${NC}"
echo ""
echo -e "${BLUE}Current Configuration:${NC}"
echo "  AWS Region: ${AWS_REGION}"
echo "  EKS Cluster: ${EKS_CLUSTER_NAME}"
echo "  Kubernetes Context: $(kubectl config current-context)"
echo ""
echo -e "${BLUE}Next Steps:${NC}"
echo "  1. Install Helm: ./install-helm.sh"
echo "  2. Install GitLab Agent: ./install-agent.sh"
echo ""

# =============================================================================
# Additional Useful Commands
# =============================================================================
echo -e "${BLUE}Useful Commands:${NC}"
echo "  # Get cluster info"
echo "  aws eks describe-cluster --name ${EKS_CLUSTER_NAME} --region ${AWS_REGION}"
echo ""
echo "  # List node groups"
echo "  aws eks list-nodegroups --cluster-name ${EKS_CLUSTER_NAME} --region ${AWS_REGION}"
echo ""
echo "  # Get nodes"
echo "  kubectl get nodes"
echo ""
echo "  # Switch kubectl context"
echo "  kubectl config use-context <context-name>"
echo ""
