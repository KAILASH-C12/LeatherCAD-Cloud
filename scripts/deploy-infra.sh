#!/bin/bash
# =============================================================================
# deploy-infra.sh — LeatherCAD Infrastructure Deployment
# =============================================================================
# Purpose:  Provisions all AWS infrastructure (VPC, EKS, ECR, IAM) using
#           Terraform and configures kubectl to talk to the new EKS cluster.
#
# Usage:    ./scripts/deploy-infra.sh
#
# Prerequisites:
#   - terraform  >= 1.5   (https://developer.hashicorp.com/terraform/install)
#   - aws-cli    >= 2.x   (https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html)
#   - AWS credentials configured (aws configure / env vars / IAM role)
#
# What it does (in order):
#   1. Validates that terraform and aws-cli are installed
#   2. Runs  terraform init
#   3. Runs  terraform plan  → saves plan to plan.tfplan
#   4. Asks for interactive confirmation
#   5. Runs  terraform apply plan.tfplan
#   6. Configures kubectl for the EKS cluster (ap-south-1)
#   7. Prints all Terraform outputs
#
# Environment variables (optional):
#   AWS_REGION      — Override the default region (default: ap-south-1)
#   TF_AUTO_APPROVE — Set to "true" to skip the confirmation prompt
# =============================================================================

set -euo pipefail

# ---------------------------------------------------------------------------
# Color helpers
# ---------------------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

info()    { echo -e "${YELLOW}[INFO]${NC}  $*"; }
success() { echo -e "${GREEN}[OK]${NC}    $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*" >&2; }
header()  { echo -e "\n${BLUE}${BOLD}══════════════════════════════════════════════${NC}"; \
            echo -e "${BLUE}${BOLD}  $*${NC}"; \
            echo -e "${BLUE}${BOLD}══════════════════════════════════════════════${NC}\n"; }
step()    { echo -e "${CYAN}→${NC} $*"; }

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
AWS_REGION="${AWS_REGION:-ap-south-1}"
EKS_CLUSTER_NAME="leathercad-eks"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
TF_DIR="${PROJECT_ROOT}/infra/terraform"
TF_AUTO_APPROVE="${TF_AUTO_APPROVE:-false}"

# ---------------------------------------------------------------------------
# Error handler
# ---------------------------------------------------------------------------
cleanup() {
  local exit_code=$?
  if [[ ${exit_code} -ne 0 ]]; then
    echo ""
    error "═══════════════════════════════════════════════"
    error "  Infrastructure deployment FAILED (exit ${exit_code})"
    error "  Check the output above for details."
    error "═══════════════════════════════════════════════"
  fi
  exit ${exit_code}
}
trap cleanup EXIT

# ===========================================================================
# Step 1 — Prerequisite checks
# ===========================================================================
header "Step 1/6 — Checking prerequisites"

check_command() {
  local cmd="$1"
  local name="${2:-$1}"
  if command -v "${cmd}" &>/dev/null; then
    local version
    version=$("${cmd}" --version 2>&1 | head -1)
    success "${name} found: ${version}"
  else
    error "${name} is not installed or not in PATH."
    error "Please install it before running this script."
    exit 1
  fi
}

check_command "terraform" "Terraform"
check_command "aws"       "AWS CLI"

# Verify AWS credentials are configured
step "Verifying AWS credentials…"
if aws sts get-caller-identity &>/dev/null; then
  AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
  success "AWS credentials valid — Account: ${AWS_ACCOUNT_ID}"
else
  error "AWS credentials not configured or expired."
  error "Run 'aws configure' or set AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY."
  exit 1
fi

# ===========================================================================
# Step 2 — Terraform Init
# ===========================================================================
header "Step 2/6 — Terraform Init"

if [[ ! -d "${TF_DIR}" ]]; then
  error "Terraform directory not found: ${TF_DIR}"
  exit 1
fi

step "Changing to ${TF_DIR}"
cd "${TF_DIR}"

info "Running terraform init…"
terraform init -input=false
success "Terraform initialized successfully."

# ===========================================================================
# Step 3 — Terraform Plan
# ===========================================================================
header "Step 3/6 — Terraform Plan"

info "Generating execution plan…"
terraform plan -out=plan.tfplan -input=false
success "Plan saved to plan.tfplan"

# ===========================================================================
# Step 4 — Confirmation
# ===========================================================================
header "Step 4/6 — Confirmation"

if [[ "${TF_AUTO_APPROVE}" == "true" ]]; then
  info "TF_AUTO_APPROVE=true — skipping confirmation."
else
  echo ""
  echo -e "${YELLOW}${BOLD}  ⚠  Review the plan above carefully.${NC}"
  echo -e "${YELLOW}${BOLD}     This will create/modify real AWS resources.${NC}"
  echo ""
  read -r -p "$(echo -e "${CYAN}  Do you want to apply this plan? (yes/no): ${NC}")" confirm
  echo ""

  if [[ "${confirm}" != "yes" ]]; then
    info "Deployment cancelled by user."
    exit 0
  fi
fi

# ===========================================================================
# Step 5 — Terraform Apply
# ===========================================================================
header "Step 5/6 — Terraform Apply"

info "Applying infrastructure changes…"
terraform apply plan.tfplan
success "Terraform apply completed successfully!"

# Clean up the plan file
rm -f plan.tfplan

# ===========================================================================
# Step 6 — Configure kubectl
# ===========================================================================
header "Step 6/6 — Configuring kubectl for EKS"

if command -v kubectl &>/dev/null; then
  step "Updating kubeconfig for cluster '${EKS_CLUSTER_NAME}' in ${AWS_REGION}…"
  aws eks update-kubeconfig \
    --region "${AWS_REGION}" \
    --name "${EKS_CLUSTER_NAME}"
  success "kubectl configured for EKS cluster."

  step "Verifying cluster connectivity…"
  if kubectl cluster-info &>/dev/null; then
    success "Cluster is reachable!"
    kubectl get nodes 2>/dev/null || info "No nodes ready yet (node group may still be provisioning)."
  else
    info "Cluster not reachable yet — nodes may still be starting up."
  fi
else
  info "kubectl not installed — skipping kubeconfig setup."
  info "Install kubectl and run:"
  info "  aws eks update-kubeconfig --region ${AWS_REGION} --name ${EKS_CLUSTER_NAME}"
fi

# ===========================================================================
# Summary — Print all Terraform outputs
# ===========================================================================
header "Deployment Complete — Terraform Outputs"

cd "${TF_DIR}"
terraform output

echo ""
success "═══════════════════════════════════════════════"
success "  LeatherCAD infrastructure is ready! 🚀"
success "═══════════════════════════════════════════════"
echo ""
info "Next steps:"
info "  1. Build & push Docker images:  ./scripts/build-and-push.sh"
info "  2. Deploy K8s workloads:        ./scripts/deploy-k8s.sh"
info "  3. Set up monitoring:           ./scripts/setup-monitoring.sh"
echo ""
