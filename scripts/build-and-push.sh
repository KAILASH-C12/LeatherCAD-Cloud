#!/bin/bash
# =============================================================================
# build-and-push.sh — LeatherCAD Docker Build & ECR Push
# =============================================================================
# Purpose:  Builds the frontend (React/Vite + Nginx) and backend (Node.js)
#           Docker images, tags them with :latest and :<git-short-hash>,
#           and pushes all tags to AWS Elastic Container Registry.
#
# Usage:    ./scripts/build-and-push.sh
#
# Prerequisites:
#   - docker        (https://docs.docker.com/get-docker/)
#   - aws-cli >= 2  (for ECR login)
#   - git           (for commit hash tagging)
#   - AWS credentials with ECR push permissions
#
# Environment variables:
#   AWS_ACCOUNT_ID  — (REQUIRED) Your 12-digit AWS account ID
#   AWS_REGION      — AWS region for ECR (default: ap-south-1)
#   VITE_API_URL    — Backend API URL baked into the frontend build
#                     (default: /api)
#   VITE_CLERK_PUBLISHABLE_KEY — Clerk auth key for frontend build
#                     (default: empty)
#
# Examples:
#   # Basic usage
#   AWS_ACCOUNT_ID=123456789012 ./scripts/build-and-push.sh
#
#   # With custom API URL
#   AWS_ACCOUNT_ID=123456789012 \
#     VITE_API_URL=https://api.leathercad.example.com \
#     ./scripts/build-and-push.sh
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
AWS_ACCOUNT_ID="${AWS_ACCOUNT_ID:?ERROR: AWS_ACCOUNT_ID env var is required.}"
AWS_REGION="${AWS_REGION:-ap-south-1}"
VITE_API_URL="${VITE_API_URL:-/api}"
VITE_CLERK_PUBLISHABLE_KEY="${VITE_CLERK_PUBLISHABLE_KEY:-}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
FRONTEND_REPO="${ECR_REGISTRY}/leathercad-frontend"
BACKEND_REPO="${ECR_REGISTRY}/leathercad-backend"

# ---------------------------------------------------------------------------
# Error handler
# ---------------------------------------------------------------------------
cleanup() {
  local exit_code=$?
  if [[ ${exit_code} -ne 0 ]]; then
    echo ""
    error "═══════════════════════════════════════════════"
    error "  Build & push FAILED (exit ${exit_code})"
    error "  Check the output above for details."
    error "═══════════════════════════════════════════════"
  fi
  exit ${exit_code}
}
trap cleanup EXIT

# ===========================================================================
# Step 1 — Prerequisite checks
# ===========================================================================
header "Step 1/5 — Checking prerequisites"

check_command() {
  local cmd="$1"
  local name="${2:-$1}"
  if command -v "${cmd}" &>/dev/null; then
    success "${name} found"
  else
    error "${name} is not installed or not in PATH."
    exit 1
  fi
}

check_command "docker" "Docker"
check_command "aws"    "AWS CLI"
check_command "git"    "Git"

# Verify Docker daemon is running
step "Checking Docker daemon…"
if docker info &>/dev/null; then
  success "Docker daemon is running."
else
  error "Docker daemon is not running. Start Docker Desktop or the Docker service."
  exit 1
fi

# Get git short hash for tagging
cd "${PROJECT_ROOT}"
GIT_SHORT_HASH=$(git rev-parse --short HEAD 2>/dev/null || echo "unknown")
if [[ "${GIT_SHORT_HASH}" == "unknown" ]]; then
  info "Not a git repository — images will only be tagged :latest"
fi

info "Configuration:"
info "  ECR Registry:   ${ECR_REGISTRY}"
info "  Frontend repo:  ${FRONTEND_REPO}"
info "  Backend repo:   ${BACKEND_REPO}"
info "  Git commit:     ${GIT_SHORT_HASH}"
info "  VITE_API_URL:   ${VITE_API_URL}"

# ===========================================================================
# Step 2 — ECR Login
# ===========================================================================
header "Step 2/5 — Logging into ECR"

step "Authenticating Docker with ECR (${AWS_REGION})…"
aws ecr get-login-password --region "${AWS_REGION}" \
  | docker login --username AWS --password-stdin "${ECR_REGISTRY}"
success "ECR authentication successful."

# ===========================================================================
# Step 3 — Build frontend image
# ===========================================================================
header "Step 3/5 — Building frontend image"

FRONTEND_DOCKERFILE="${PROJECT_ROOT}/Dockerfile.client"

if [[ ! -f "${FRONTEND_DOCKERFILE}" ]]; then
  error "Frontend Dockerfile not found: ${FRONTEND_DOCKERFILE}"
  exit 1
fi

step "Building ${FRONTEND_REPO}:${GIT_SHORT_HASH}…"
docker build \
  -f "${FRONTEND_DOCKERFILE}" \
  --build-arg "VITE_API_URL=${VITE_API_URL}" \
  --build-arg "VITE_CLERK_PUBLISHABLE_KEY=${VITE_CLERK_PUBLISHABLE_KEY}" \
  -t "${FRONTEND_REPO}:${GIT_SHORT_HASH}" \
  -t "${FRONTEND_REPO}:latest" \
  "${PROJECT_ROOT}"

success "Frontend image built successfully."
info "  Tags: ${GIT_SHORT_HASH}, latest"

# ===========================================================================
# Step 4 — Build backend image
# ===========================================================================
header "Step 4/5 — Building backend image"

BACKEND_DOCKERFILE="${PROJECT_ROOT}/server/Dockerfile"

if [[ ! -f "${BACKEND_DOCKERFILE}" ]]; then
  error "Backend Dockerfile not found: ${BACKEND_DOCKERFILE}"
  exit 1
fi

# The backend Dockerfile expects to be built from the project root
# because it COPYs package*.json and server/ directory
step "Building ${BACKEND_REPO}:${GIT_SHORT_HASH}…"
docker build \
  -f "${BACKEND_DOCKERFILE}" \
  -t "${BACKEND_REPO}:${GIT_SHORT_HASH}" \
  -t "${BACKEND_REPO}:latest" \
  "${PROJECT_ROOT}"

success "Backend image built successfully."
info "  Tags: ${GIT_SHORT_HASH}, latest"

# ===========================================================================
# Step 5 — Push all images to ECR
# ===========================================================================
header "Step 5/5 — Pushing images to ECR"

push_image() {
  local image="$1"
  step "Pushing ${image}…"
  docker push "${image}"
  success "Pushed ${image}"
}

info "Pushing frontend images…"
push_image "${FRONTEND_REPO}:${GIT_SHORT_HASH}"
push_image "${FRONTEND_REPO}:latest"
echo ""

info "Pushing backend images…"
push_image "${BACKEND_REPO}:${GIT_SHORT_HASH}"
push_image "${BACKEND_REPO}:latest"

# ===========================================================================
# Summary
# ===========================================================================
echo ""
success "═══════════════════════════════════════════════"
success "  All images built and pushed to ECR! 🐳"
success "═══════════════════════════════════════════════"
echo ""
echo -e "${BOLD}Images pushed:${NC}"
echo -e "  ${CYAN}Frontend:${NC}"
echo -e "    • ${FRONTEND_REPO}:${GIT_SHORT_HASH}"
echo -e "    • ${FRONTEND_REPO}:latest"
echo -e "  ${CYAN}Backend:${NC}"
echo -e "    • ${BACKEND_REPO}:${GIT_SHORT_HASH}"
echo -e "    • ${BACKEND_REPO}:latest"
echo ""
info "Next steps:"
info "  1. Deploy to Kubernetes:  ./scripts/deploy-k8s.sh"
info "  2. Set up monitoring:     ./scripts/setup-monitoring.sh"
echo ""
