#!/usr/bin/env bash
# Idempotent GCP bootstrap for vk-platform-engineering.
# Uses the active gcloud user session. Never creates service-account JSON keys.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ID="vk-platform-engineering"
PROJECT_NAME="VK Platform Engineering"
STATE_BUCKET="gs://vk-platform-engineering-tfstate"
STATE_LOCATION="us-east1"

# Read KEY=value from repo-root .env. Supports write_env single quotes and
# plain or double-quoted dotenv values. Does not execute the file.
read_dotenv() {
  local key="$1" file="$ROOT/.env" line value
  [[ -f "$file" ]] || return 1
  line=$(grep -E "^${key}=" "$file" | tail -n1) || return 1
  value="${line#*=}"
  value="${value%$'\r'}"
  if [[ "$value" == \'*\' || "$value" == \"*\" ]]; then
    value="${value:1:${#value}-2}"
  fi
  printf '%s' "$value"
}

load_billing_account_id() {
  if [[ -n "${BILLING_ACCOUNT_ID:-}" ]]; then
    return 0
  fi
  BILLING_ACCOUNT_ID="$(read_dotenv BILLING_ACCOUNT_ID || true)"
  [[ -n "${BILLING_ACCOUNT_ID:-}" ]]
}

require_billing_account_id() {
  if load_billing_account_id; then
    return 0
  fi
  echo "BILLING_ACCOUNT_ID is required (export it, or set it in $ROOT/.env)." >&2
  echo "Run ./scripts/gcp-bootstrap-wizard.sh to capture it." >&2
  exit 1
}

self_check() {
  require_billing_account_id
  printf 'self-check ok: BILLING_ACCOUNT_ID=%s\n' "$BILLING_ACCOUNT_ID"
}

ensure_gcloud() {
  if ! command -v gcloud >/dev/null 2>&1; then
    echo "gcloud is not installed. Install the Google Cloud SDK, then re-run." >&2
    exit 1
  fi
}

ensure_project() {
  if gcloud projects describe "$PROJECT_ID" >/dev/null 2>&1; then
    echo "project $PROJECT_ID already exists"
    return 0
  fi
  echo "creating project $PROJECT_ID"
  # This account has no GCP organization; do not pass --organization or --folder.
  gcloud projects create "$PROJECT_ID" --name="$PROJECT_NAME"
}

link_billing() {
  local current
  current="$(gcloud billing projects describe "$PROJECT_ID" --format='value(billingAccountName)' 2>/dev/null || true)"
  if [[ "$current" == "billingAccounts/${BILLING_ACCOUNT_ID}" ]]; then
    echo "billing account $BILLING_ACCOUNT_ID already linked to $PROJECT_ID"
    return 0
  fi
  echo "linking billing account $BILLING_ACCOUNT_ID to $PROJECT_ID"
  gcloud billing projects link "$PROJECT_ID" --billing-account="$BILLING_ACCOUNT_ID"
}

enable_apis() {
  echo "enabling required APIs on $PROJECT_ID"
  gcloud services enable \
    storage.googleapis.com \
    cloudresourcemanager.googleapis.com \
    iam.googleapis.com \
    iamcredentials.googleapis.com \
    sts.googleapis.com \
    --project="$PROJECT_ID"
}

ensure_state_bucket() {
  if gcloud storage buckets describe "$STATE_BUCKET" --project="$PROJECT_ID" >/dev/null 2>&1; then
    echo "state bucket $STATE_BUCKET already exists"
  else
    echo "creating state bucket $STATE_BUCKET in $STATE_LOCATION"
    gcloud storage buckets create "$STATE_BUCKET" \
      --project="$PROJECT_ID" \
      --location="$STATE_LOCATION" \
      --uniform-bucket-level-access \
      --public-access-prevention
  fi
  echo "updating $STATE_BUCKET: uniform access, public access prevention, versioning"
  gcloud storage buckets update "$STATE_BUCKET" \
    --uniform-bucket-level-access \
    --public-access-prevention \
    --versioning
}

main() {
  if [[ "${1:-}" == "--self-check" ]]; then
    self_check
    return 0
  fi
  require_billing_account_id
  ensure_gcloud
  ensure_project
  link_billing
  enable_apis
  ensure_state_bucket
  echo "bootstrap complete: $PROJECT_ID / $STATE_BUCKET"
}

main "$@"
