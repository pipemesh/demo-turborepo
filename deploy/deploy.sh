#!/usr/bin/env bash
# A puppet deploy: ships the service's bundle "to" an environment and
# smoke-tests it. Swap for your real rollout.
set -euo pipefail
svc=$1; env=$2
# $BUNDLE is the build job's bundle entry, where Pipemesh landed it: the
# file, or its folder under .pipemesh-artifacts/ (DESIGN-V155 §3.3).
bundle=${BUNDLE:?"the deploy consumes the bundle of the build job as BUNDLE"}
[ -d "$bundle" ] && bundle=$bundle/$svc.mjs
[ -f "$bundle" ] || { echo "missing $bundle: the build job's artifact did not arrive" >&2; exit 1; }
echo "deploying $svc to $env: $(sha256sum "$bundle" | cut -c1-12)"
PORT=18080 node "$bundle" & pid=$!
trap 'kill $pid 2>/dev/null' EXIT
for _ in $(seq 1 50); do curl -fsS localhost:18080 2>/dev/null && break; sleep 0.2; done
echo
echo "$svc is live in $env"
