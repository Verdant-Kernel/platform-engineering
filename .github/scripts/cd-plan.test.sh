#!/usr/bin/env bash
# One check: CD keeps the binary plan private and refuses a leaked secret.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="$ROOT/.github/scripts/cd-plan.sh"
WORKFLOW="$ROOT/.github/workflows/cd.yml"
WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

fail() {
  echo "FAIL $*" >&2
  exit 1
}

grep -Fq 'path: infra/tfplan' "$WORKFLOW" && fail "workflow uploads binary tfplan"
grep -Fq 'gcloud storage cp tfplan' "$WORKFLOW" || fail "workflow does not store tfplan in GCS"
grep -Fq 'path: infra/plan.txt' "$WORKFLOW" || fail "workflow does not publish plan.txt"
grep -Fq 'actions/download-artifact' "$WORKFLOW" && fail "apply still downloads a GitHub artifact"
grep -Fq 'tofu plan -input=false -no-color -out=tfplan' "$WORKFLOW" || fail "workflow lost tofu plan"
grep -Fq 'run-checked' "$WORKFLOW" || fail "workflow does not keep plan/apply logs private until checked"

mkdir -p "$WORKDIR/bin"
cat > "$WORKDIR/bin/gcloud" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${1:-}" == "secrets" && "${2:-}" == "list" ]]; then
  echo "projects/vk-platform-engineering/secrets/fixture"
  exit 0
fi
if [[ "${1:-}" == "secrets" && "${2:-}" == "versions" && "${3:-}" == "access" ]]; then
  printf '%s' "fixture-secret-value"
  exit 0
fi
echo "unexpected gcloud $*" >&2
exit 1
EOF
chmod +x "$WORKDIR/bin/gcloud"

printf '%s\n' 'No changes. Your infrastructure matches the configuration.' > "$WORKDIR/clean.txt"
GCP_PROJECT_ID=vk-platform-engineering PATH="$WORKDIR/bin:$PATH" \
  bash "$SCRIPT" assert-plan-redacted "$WORKDIR/clean.txt"

printf '%s\n' 'password = fixture-secret-value' > "$WORKDIR/leaky.txt"
if GCP_PROJECT_ID=vk-platform-engineering PATH="$WORKDIR/bin:$PATH" \
  bash "$SCRIPT" assert-plan-redacted "$WORKDIR/leaky.txt" >/dev/null 2>&1; then
  fail "redaction check allowed a plan that contains the fixture secret"
fi

cat > "$WORKDIR/state.txt" <<'EOF'
{"terraform_version":"1.12.3","resources":[]}
EOF
if GCP_PROJECT_ID=vk-platform-engineering PATH="$WORKDIR/bin:$PATH" \
  bash "$SCRIPT" assert-plan-redacted "$WORKDIR/state.txt" >/dev/null 2>&1; then
  fail "redaction check allowed Tofu state JSON"
fi

echo "ok cd plan stays private and redacted"
