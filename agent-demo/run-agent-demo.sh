#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST="$SCRIPT_DIR/manifests.yaml"

RUNC_POD="agent-sandbox-runc"
KATA_POD="agent-sandbox-kata"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

cleanup() {
    echo -e "\n${YELLOW}[Cleanup] Removing AI Agent sandbox pods...${NC}"
    kubectl delete -f "$MANIFEST" --ignore-not-found=true --wait=false > /dev/null 2>&1 || true
    echo -e "${GREEN}[Cleanup] Done.${NC}"
}

if [[ "$1" == "--cleanup" || "$1" == "-c" ]]; then
    cleanup
    exit 0
fi

echo -e "${BOLD}${CYAN}================================================================${NC}"
echo -e "${BOLD}${CYAN}   Kata Containers for AI Agents — Security Isolation Demo      ${NC}"
echo -e "${BOLD}${CYAN}================================================================${NC}"
echo ""
echo -e "[1/3] Deploying AI Agent sandbox pods (runc vs kata)..."
kubectl apply -f "$MANIFEST"

echo -e "[2/3] Waiting for sandbox pods to be Ready..."
kubectl wait --for=condition=Ready pod/"$RUNC_POD" --timeout=60s
kubectl wait --for=condition=Ready pod/"$KATA_POD" --timeout=90s

echo -e "[3/3] Running Simulated AI Agent security scenarios...\n"

run_scenario() {
    local title="$1"
    local cmd="$2"

    echo -e "${BOLD}${YELLOW}>>> $title${NC}"
    echo -e "${CYAN}[runc]${NC} ($RUNC_POD):"
    kubectl exec "$RUNC_POD" -- sh -c "$cmd" 2>&1 | sed 's/^/  /'
    echo -e "${GREEN}[kata]${NC} ($KATA_POD):"
    kubectl exec "$KATA_POD" -- sh -c "$cmd" 2>&1 | sed 's/^/  /'
    echo ""
}

# Scenario 1: Kernel & OS Isolation
run_scenario \
    "Scenario 1: Kernel & OS Isolation (AI Agent probes host kernel)" \
    "echo \"Kernel: \$(uname -r)\"; head -n 1 /proc/version"

# Scenario 2: Hardware & Device Visibility
run_scenario \
    "Scenario 2: Hardware & Device Visibility (AI Agent scans /dev & CPU)" \
    "echo \"/dev entries: \$(ls /dev | wc -l)\"; echo \"Visible CPUs: \$(nproc)\"; grep -m 1 'model name' /proc/cpuinfo || true"

# Scenario 3: Privilege, Capabilities & Escape Surface
run_scenario \
    "Scenario 3: Privilege & Escape Surface (AI Agent checks caps & host mounts)" \
    "id; grep CapEff /proc/self/status; ls -d /var/run/docker.sock /host 2>/dev/null || echo 'No host sockets/mounts exposed'"

echo -e "${BOLD}${CYAN}================================================================${NC}"
echo -e "${BOLD}Summary:${NC}"
echo -e "  - ${CYAN}runc${NC}: Shares the host kernel directly. If an AI-generated script"
echo -e "    exploits a kernel vulnerability, the host node is at risk."
echo -e "  - ${GREEN}kata${NC}: Runs inside a dedicated microVM with its own guest kernel"
echo -e "    and virtualized devices, isolating untrusted AI agent code."
echo -e "${BOLD}${CYAN}================================================================${NC}"

if [[ "$1" != "--no-cleanup" ]]; then
    cleanup
else
    echo -e "\n${YELLOW}Pods kept running (--no-cleanup). Run './run-agent-demo.sh --cleanup' to delete them.${NC}"
fi
