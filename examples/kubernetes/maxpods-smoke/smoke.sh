#!/usr/bin/env bash
# Smoke test for doctl --max-pods-per-node against the live DOKS API.
#
# Usage:
#   ./examples/kubernetes/maxpods-smoke/smoke.sh                 # safe mode (list + 422 checks)
#   MODE=create ./examples/kubernetes/maxpods-smoke/smoke.sh     # also create & delete clusters (omitted, 110, 220, 450)
#
# Optional env vars:
#   DOCTL_BIN  path to a prebuilt doctl binary (default: builds ./cmd/doctl to a temp file)
#   REGION     region for create requests (default: sgp1)
#   VERSION    supported version for create requests (default: 1.36.5-do.3)

set -euo pipefail

MODE="${MODE:-safe}"
REGION="${REGION:-sgp1}"
VERSION="${VERSION:-1.36.5-do.3}"
NP="name=pool-a;size=s-1vcpu-2gb;count=1"

if [[ -n "${DOCTL_BIN:-}" ]]; then
  BIN="$DOCTL_BIN"
else
  BIN="$(mktemp -t doctl-maxpods.XXXXXX)"
  trap 'rm -f "$BIN"' EXIT
  echo "Building doctl from ./cmd/doctl..."
  go build -o "$BIN" ./cmd/doctl
fi

echo "=== 1. List clusters with MaxPodsPerNode column ==="
"$BIN" kubernetes cluster list --format ID,Name,Region,Version,Status,MaxPodsPerNode --trace

echo ""
echo "=== 2. Create with --max-pods-per-node 200 (expect 422) ==="
"$BIN" kubernetes cluster create doctl-smoke-bad-val \
  --region "$REGION" --version "$VERSION" --max-pods-per-node 200 \
  --node-pool "$NP" --wait=false --trace || true

echo ""
echo "=== 3. Create with --max-pods-per-node 220 on 1.34.12-do.2 (expect 422) ==="
"$BIN" kubernetes cluster create doctl-smoke-old-ver \
  --region "$REGION" --version 1.34.12-do.2 --max-pods-per-node 220 \
  --node-pool "$NP" --wait=false --trace || true

if [[ "$MODE" != "create" ]]; then
  echo ""
  echo "Done (safe mode). Set MODE=create to also test creating & deleting clusters (omitted, 110, 220, 450)."
  exit 0
fi

create_and_delete() {
  local name="$1"
  shift
  echo ""
  echo "=== Create $name ($*) ==="
  local id
  id="$("$BIN" kubernetes cluster create "$name" \
    --region "$REGION" --version "$VERSION" --node-pool "$NP" --wait=false \
    "$@" -o json --trace | jq -r '(if type == "array" then .[0] else . end).id')"
  echo "Created ID: $id"
  "$BIN" kubernetes cluster get "$id" --format ID,Name,Status,MaxPodsPerNode --trace
  "$BIN" kubernetes cluster delete "$id" --force --trace
  echo "Deleted $id"
}

create_and_delete "doctl-smoke-omit"
create_and_delete "doctl-smoke-110" --max-pods-per-node 110
create_and_delete "doctl-smoke-220" --max-pods-per-node 220
create_and_delete "doctl-smoke-450" --max-pods-per-node 450
