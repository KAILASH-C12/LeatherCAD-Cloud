#!/bin/bash
# =============================================================================
# deploy-k8s.sh — LeatherCAD Kubernetes Deployment
# =============================================================================
# Purpose:  Applies all Kubernetes manifests in the correct dependency order,
#           waits for rollouts to complete, and prints final pod status.
#
# Usage:    ./scripts/deploy-k8s.sh
#
# Prerequisites:
#   - kubectl configured for the target cluster (run deploy-infra.sh first)
#   - Docker images already pushed to ECR (run build-and-push.sh first)
#
# Manifest apply order:
#   1.  k8s/namespace.yaml            — leathercad namespace
#   2.  k8s/backend/secrets.yaml      — database & API secrets
#   3.  k8s/backend/deployment.yaml   — Node.js API server
#   4.  k8s/backend/service.yaml      — ClusterIP for backend
#   5.  k8s/backend/hpa.yaml          — Backend autoscaler
#   6.  k8s/frontend/deployment.yaml  — Nginx + React SPA
#   7.  k8s/frontend/service.yaml     — ClusterIP for frontend
#   8.  k8s/frontend/hpa.yaml         — Frontend autoscaler
#   9.  k8s/ingress.yaml              — ALB Ingress
#   10. k8s/servicemonitor.yaml       — Prometheus ServiceMonitor
#
# Environment variables (optional):
#   NAMESPACE — Override target namespace (default: leathercad)
#   TIMEOUT   — Rollout wait timeout  (default: 300s)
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
NC='\033[0m'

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
NAMESPACE="${NAMESPACE:-leathercad}"
TIMEOUT="${TIMEOUT:-300s}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
K8S_DIR="${PROJECT_ROOT}/k8s"

# ---------------------------------------------------------------------------
# Error handler
# ---------------------------------------------------------------------------
cleanup() {
  local exit_code=$?
  if [[ ${exit_code} -ne 0 ]]; then
    echo ""
    error "═══════════════════════════════════════════════"
    error "  Kubernetes deployment FAILED (exit ${exit_code})"
    error "  Run 'kubectl get events -n ${NAMESPACE} --sort-by=.lastTimestamp'"
    error "  to investigate what went wrong."
    error "═══════════════════════════════════════════════"
  fi
  exit ${exit_code}
}
trap cleanup EXIT

# ---------------------------------------------------------------------------
# Helper — apply a single manifest
# ---------------------------------------------------------------------------
apply_manifest() {
  local file="$1"
  local rel_path="${file#${PROJECT_ROOT}/}"

  if [[ ! -f "${file}" ]]; then
    error "Manifest not found: ${rel_path}"
    exit 1
  fi

  step "Applying ${rel_path}…"
  kubectl apply -f "${file}"
  success "Applied ${rel_path}"
}

# ===========================================================================
# Step 1 — Prerequisite checks
# ===========================================================================
header "Step 1/4 — Checking prerequisites"

if ! command -v kubectl &>/dev/null; then
  error "kubectl is not installed or not in PATH."
  exit 1
fi
success "kubectl found: $(kubectl version --client --short 2>/dev/null || kubectl version --client -o yaml 2>/dev/null | head -3)"

step "Checking cluster connectivity…"
if kubectl cluster-info &>/dev/null; then
  CLUSTER_INFO=$(kubectl config current-context 2>/dev/null || echo "unknown")
  success "Connected to cluster: ${CLUSTER_INFO}"
else
  error "Cannot reach the Kubernetes cluster."
  error "Run './scripts/deploy-infra.sh' first, or check your kubeconfig."
  exit 1
fi

# Verify K8s manifest directory exists
if [[ ! -d "${K8S_DIR}" ]]; then
  error "Kubernetes manifests directory not found: ${K8S_DIR}"
  exit 1
fi
success "Manifests directory: ${K8S_DIR}"

# ===========================================================================
# Step 2 — Apply manifests (in dependency order)
# ===========================================================================
header "Step 2/4 — Applying Kubernetes manifests"

# --- Namespace (must be first) ---
info "Creating namespace…"
apply_manifest "${K8S_DIR}/namespace.yaml"
echo ""

# --- Backend stack ---
info "Deploying backend services…"
apply_manifest "${K8S_DIR}/backend/secrets.yaml"
apply_manifest "${K8S_DIR}/backend/deployment.yaml"
apply_manifest "${K8S_DIR}/backend/service.yaml"
apply_manifest "${K8S_DIR}/backend/hpa.yaml"
echo ""

# --- Frontend stack ---
info "Deploying frontend services…"
apply_manifest "${K8S_DIR}/frontend/deployment.yaml"
apply_manifest "${K8S_DIR}/frontend/service.yaml"
apply_manifest "${K8S_DIR}/frontend/hpa.yaml"
echo ""

# --- Ingress & monitoring hooks ---
info "Deploying ingress and service monitor…"
apply_manifest "${K8S_DIR}/ingress.yaml"
if kubectl get crd servicemonitors.monitoring.coreos.com &>/dev/null; then
  apply_manifest "${K8S_DIR}/servicemonitor.yaml"
else
  info "ServiceMonitor CRD not found. Skipping servicemonitor.yaml"
fi
echo ""

success "All manifests applied successfully."

# ===========================================================================
# Step 3 — Wait for rollouts
# ===========================================================================
header "Step 3/4 — Waiting for rollouts to complete"

wait_for_rollout() {
  local deployment="$1"
  local ns="${2:-${NAMESPACE}}"
  step "Waiting for deployment/${deployment} in ${ns} (timeout: ${TIMEOUT})…"
  if kubectl rollout status "deployment/${deployment}" -n "${ns}" --timeout="${TIMEOUT}"; then
    success "deployment/${deployment} is ready."
  else
    error "deployment/${deployment} failed to roll out within ${TIMEOUT}."
    return 1
  fi
}

wait_for_rollout "backend"  "${NAMESPACE}"
wait_for_rollout "frontend" "${NAMESPACE}"

success "All deployments rolled out successfully."

# ===========================================================================
# Step 4 — Print status summary
# ===========================================================================
header "Step 4/4 — Deployment Status"

echo -e "${BOLD}Pods:${NC}"
kubectl get pods -n "${NAMESPACE}" -o wide
echo ""

echo -e "${BOLD}Services:${NC}"
kubectl get svc -n "${NAMESPACE}"
echo ""

echo -e "${BOLD}Ingress:${NC}"
kubectl get ingress -n "${NAMESPACE}" 2>/dev/null || info "No ingress resources found."
echo ""

echo -e "${BOLD}Horizontal Pod Autoscalers:${NC}"
kubectl get hpa -n "${NAMESPACE}" 2>/dev/null || info "No HPA resources found."
echo ""

# Try to get the ingress address
INGRESS_HOST=$(kubectl get ingress -n "${NAMESPACE}" -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")
if [[ -n "${INGRESS_HOST}" ]]; then
  echo ""
  success "Application URL: http://${INGRESS_HOST}"
else
  info "Ingress address not yet assigned (ALB may still be provisioning)."
  info "Check again with: kubectl get ingress -n ${NAMESPACE}"
fi

echo ""
success "═══════════════════════════════════════════════"
success "  LeatherCAD workloads deployed! 🚀"
success "═══════════════════════════════════════════════"
echo ""
info "Next steps:"
info "  1. Set up monitoring:  ./scripts/setup-monitoring.sh"
info "  2. Check logs:         kubectl logs -n ${NAMESPACE} -l app=leathercad-backend -f"
info "  3. Port-forward:       kubectl port-forward svc/leathercad-frontend 8080:80 -n ${NAMESPACE}"
echo ""
