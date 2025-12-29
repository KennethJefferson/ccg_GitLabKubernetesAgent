# Changelog

All notable changes to the GitLab Kubernetes Agent project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2024-01-15

### Added

- Initial project setup with complete documentation
- GitLab Kubernetes Agent configuration files
- CI/CD pipeline for automated deployments
- Kubernetes deployment manifests
- Infrastructure setup scripts:
  - `install-kubectl.sh` - kubectl installation for Linux
  - `install-helm.sh` - Helm 3 installation
  - `install-agent.sh` - GitLab agent installation helper
  - `configure-aws.sh` - AWS CLI configuration
- Comprehensive documentation:
  - `README.md` - Project overview and quick start
  - `USAGE.md` - Detailed usage instructions
  - Step-by-step guides in `docs/` folder
- Agent configuration template with CI access
- Sample application deployment manifest

### Features

- **Secure Cluster Integration**: No kubeconfig storage required
- **GitOps Workflow**: Git-based deployment triggers
- **Multi-Environment Support**: Configurable for dev/test/prod
- **Real-time Monitoring**: Agent status visible in GitLab
- **AWS EKS Integration**: Complete EKS cluster setup guide

### Documentation

- Infrastructure setup guide
- Agent registration walkthrough
- Agent installation instructions
- Deployment workflow documentation
- Troubleshooting common issues

### Technical Specifications

- GitLab Kubernetes Agent v17.x
- Kubernetes 1.30 compatibility
- Helm 3.x for agent installation
- AWS EKS cluster support
- LoadBalancer service type for external access

---

## [Unreleased]

### Planned

- Add support for multiple cluster configurations
- Implement GitOps sync with automatic deployments
- Add monitoring and alerting integration
- Create Terraform scripts for infrastructure provisioning
- Add support for private container registries
- Implement RBAC configuration for agent
- Add network policies for agent namespace

### Under Consideration

- Azure AKS support
- Google GKE support
- ArgoCD integration example
- Flux CD integration example
- Prometheus/Grafana monitoring stack

---

## Version History Summary

| Version | Date | Description |
|---------|------|-------------|
| 1.0.0 | 2024-01-15 | Initial release with complete GitLab Kubernetes Agent setup |

---

## Migration Notes

### From Traditional Kubeconfig Integration

If migrating from the traditional kubeconfig-based GitLab Kubernetes integration:

1. Remove kubeconfig files from GitLab CI/CD variables
2. Install the GitLab Agent in your cluster
3. Update `.gitlab-ci.yml` to use `KUBE_CONTEXT` variable
4. Update pipeline to use `kubectl config use-context`
5. Test deployment in a non-production environment first

### Agent Version Compatibility

| GitLab Version | Recommended Agent Version |
|----------------|--------------------------|
| 17.3.x | v17.3.x or v17.1.0-rc6 |
| 17.2.x | v17.2.x |
| 17.1.x | v17.1.x |
| 17.0.x | v17.0.x |

**Note**: Always check the [GitLab Agent releases page](https://gitlab.com/gitlab-org/cluster-integration/gitlab-agent/-/releases) for the latest stable version.
