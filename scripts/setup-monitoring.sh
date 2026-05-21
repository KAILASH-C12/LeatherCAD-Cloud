#!/bin/bash
# =============================================================================
# setup-monitoring.sh — LeatherCAD Monitoring Stack
# =============================================================================
# Purpose:  Deploys the full observability stack (Prometheus, Alertmanager,
#           Grafana) to the Kubernetes cluster, waits for all components to
#           be ready, and prints access URLs with default credentials.
#
# Usage:    ./scripts/setup-monitoring.sh
#
# Prerequisites:
#   - kubectl configured for the target cluster
#   - Monitoring K8s manifests in k8s/monitoring/
#
# Manifest apply order:
#   1.  k8s/monitoring/namespace.yaml              — monitoring namespace
#   2.  k8s/monitoring/prometheus-config.yaml       — Prometheus scrape config
#   3.  k8s/monitoring/prometheus-deployment.yaml   — Prometheus server
#   4.  k8s/monitoring/prometheus-service.yaml      — Prometheus service
#   5.  k8s/monitoring/alertmanager-config.yaml     — Alertmanager config
#   6.  k8s/monitoring/alertmanager-deployment.yaml — Alertmanager server
#   7.  k8s/monitoring/alertmanager-service.yaml    — Alertmanager service
#   8.  k8s/monitoring/grafana-datasource-configmap.yaml — Grafana datasource
#   9.  k8s/monitoring/grafana-dashboards-configmap.yaml — Grafana dashboards
#   10. k8s/monitoring/grafana-deployment.yaml      — Grafana server
#   11. k8s/monitoring/grafana-service.yaml         — Grafana service
#
# Environment variables (optional):
#   MONITORING_NS — Override namespace (default: monitoring)
#   TIMEOUT       — Rollout wait timeout (default: 300s)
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
MAGENTA='\033[0;35m'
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
MONITORING_NS="${MONITORING_NS:-monitoring}"
TIMEOUT="${TIMEOUT:-300s}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
MON_DIR="${PROJECT_ROOT}/k8s/monitoring"

# ---------------------------------------------------------------------------
# Error handler
# ---------------------------------------------------------------------------
cleanup() {
  local exit_code=$?
  if [[ ${exit_code} -ne 0 ]]; then
    echo ""
    error "═══════════════════════════════════════════════"
    error "  Monitoring setup FAILED (exit ${exit_code})"
    error "  Run 'kubectl get events -n ${MONITORING_NS} --sort-by=.lastTimestamp'"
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
header "Step 1/5 — Checking prerequisites"

if ! command -v kubectl &>/dev/null; then
  error "kubectl is not installed or not in PATH."
  exit 1
fi
success "kubectl found"

step "Checking cluster connectivity…"
if kubectl cluster-info &>/dev/null; then
  success "Cluster is reachable."
else
  error "Cannot reach the Kubernetes cluster."
  error "Run './scripts/deploy-infra.sh' first, or check your kubeconfig."
  exit 1
fi

if [[ ! -d "${MON_DIR}" ]]; then
  error "Monitoring manifests directory not found: ${MON_DIR}"
  error "Expected path: k8s/monitoring/"
  exit 1
fi
success "Monitoring manifests directory: ${MON_DIR}"

# ===========================================================================
# Step 2 — Deploy Prometheus
# ===========================================================================
header "Step 2/5 — Deploying Prometheus"

apply_manifest "${MON_DIR}/namespace.yaml"
echo ""

info "Applying Prometheus configuration…"
apply_manifest "${MON_DIR}/prometheus-config.yaml"
apply_manifest "${MON_DIR}/prometheus-deployment.yaml"
apply_manifest "${MON_DIR}/prometheus-service.yaml"
success "Prometheus manifests applied."

# ===========================================================================
# Step 3 — Deploy Alertmanager
# ===========================================================================
header "Step 3/5 — Deploying Alertmanager"

info "Applying Alertmanager configuration…"
apply_manifest "${MON_DIR}/alertmanager-config.yaml"
apply_manifest "${MON_DIR}/alertmanager-deployment.yaml"
apply_manifest "${MON_DIR}/alertmanager-service.yaml"
success "Alertmanager manifests applied."

# ===========================================================================
# Step 4 — Deploy Grafana
# ===========================================================================
header "Step 4/5 — Deploying Grafana"

info "Applying Grafana configuration and dashboards…"
apply_manifest "${MON_DIR}/grafana-datasource-configmap.yaml"
apply_manifest "${MON_DIR}/grafana-dashboards-configmap.yaml"
apply_manifest "${MON_DIR}/grafana-deployment.yaml"
apply_manifest "${MON_DIR}/grafana-service.yaml"
success "Grafana manifests applied."

# ===========================================================================
# Step 5 — Wait for rollouts & print status
# ===========================================================================
header "Step 5/5 — Waiting for deployments to be ready"

wait_for_rollout() {
  local deployment="$1"
  local ns="${2:-${MONITORING_NS}}"
  step "Waiting for deployment/${deployment} in ${ns} (timeout: ${TIMEOUT})…"
  if kubectl rollout status "deployment/${deployment}" -n "${ns}" --timeout="${TIMEOUT}"; then
    success "deployment/${deployment} is ready."
  else
    error "deployment/${deployment} failed to roll out within ${TIMEOUT}."
    return 1
  fi
}

wait_for_rollout "prometheus"    "${MONITORING_NS}"
wait_for_rollout "alertmanager"  "${MONITORING_NS}"
wait_for_rollout "grafana"       "${MONITORING_NS}"

success "All monitoring components are ready!"

# ===========================================================================
# Summary — Access URLs & Credentials
# ===========================================================================
header "Monitoring Stack — Status & Access"

echo -e "${BOLD}Pods:${NC}"
kubectl get pods -n "${MONITORING_NS}" -o wide
echo ""

echo -e "${BOLD}Services:${NC}"
kubectl get svc -n "${MONITORING_NS}"
echo ""

# ---------------------------------------------------------------------------
# Print access information
# ---------------------------------------------------------------------------
echo -e "${BLUE}${BOLD}══════════════════════════════════════════════${NC}"
echo -e "${BLUE}${BOLD}  Access Information${NC}"
echo -e "${BLUE}${BOLD}══════════════════════════════════════════════${NC}"
echo ""

# Prometheus
PROM_PORT=$(kubectl get svc prometheus -n "${MONITORING_NS}" -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null || echo "")
echo -e "  ${MAGENTA}${BOLD}Prometheus${NC}"
echo -e "    Port-forward:  ${CYAN}kubectl port-forward svc/prometheus 9090:9090 -n ${MONITORING_NS}${NC}"
echo -e "    URL:           ${GREEN}http://localhost:9090${NC}"
[[ -n "${PROM_PORT}" ]] && echo -e "    NodePort:      ${GREEN}http://<node-ip>:${PROM_PORT}${NC}"
echo ""

# Alertmanager
ALERT_PORT=$(kubectl get svc alertmanager -n "${MONITORING_NS}" -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null || echo "")
echo -e "  ${MAGENTA}${BOLD}Alertmanager${NC}"
echo -e "    Port-forward:  ${CYAN}kubectl port-forward svc/alertmanager 9093:9093 -n ${MONITORING_NS}${NC}"
echo -e "    URL:           ${GREEN}http://localhost:9093${NC}"
[[ -n "${ALERT_PORT}" ]] && echo -e "    NodePort:      ${GREEN}http://<node-ip>:${ALERT_PORT}${NC}"
echo ""

# Grafana
GRAFANA_PORT=$(kubectl get svc grafana -n "${MONITORING_NS}" -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null || echo "")
echo -e "  ${MAGENTA}${BOLD}Grafana${NC}"
echo -e "    Port-forward:  ${CYAN}kubectl port-forward svc/grafana 3000:3000 -n ${MONITORING_NS}${NC}"
echo -e "    URL:           ${GREEN}http://localhost:3000${NC}"
[[ -n "${GRAFANA_PORT}" ]] && echo -e "    NodePort:      ${GREEN}http://<node-ip>:${GRAFANA_PORT}${NC}"
echo ""
echo -e "    ${BOLD}Default Credentials:${NC}"
echo -e "      Username:    ${CYAN}admin${NC}"
echo -e "      Password:    ${CYAN}admin${NC}"
echo -e "      ${YELLOW}⚠  Change the default password on first login!${NC}"
echo ""

echo ""
success "═══════════════════════════════════════════════"
success "  Monitoring stack deployed successfully! 📊"
success "═══════════════════════════════════════════════"
echo ""
info "Quick start — open all dashboards at once:"
info "  kubectl port-forward svc/prometheus 9090:9090 -n ${MONITORING_NS} &"
info "  kubectl port-forward svc/alertmanager 9093:9093 -n ${MONITORING_NS} &"
info "  kubectl port-forward svc/grafana 3000:3000 -n ${MONITORING_NS} &"
echo ""
info "Then open in your browser:"
info "  Prometheus:    http://localhost:9090"
info "  Alertmanager:  http://localhost:9093"
info "  Grafana:       http://localhost:3000"
echo ""
