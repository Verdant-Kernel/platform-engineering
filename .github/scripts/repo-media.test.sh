#!/usr/bin/env bash
# One check: org repos can publish with public WIF IDs, and the docs stay key-free.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
README="$ROOT/README.md"
ONBOARD="$ROOT/docs/repo-media.md"
MEDIA_TF="$ROOT/infra/repo_media.tf"

fail() {
  echo "FAIL $*" >&2
  exit 1
}

grep -Fq 'assertion.repository_owner_id == \"${var.github_owner_id}\"' "$MEDIA_TF" \
  || fail "upload federation is not pinned to the immutable GitHub org ID"
grep -Fq '"google.subject"                = "assertion.repository_id"' "$MEDIA_TF" \
  || fail "upload federation still maps google.subject from GitHub sub"
grep -Fq 'roles/storage.objectCreator' "$MEDIA_TF" \
  || fail "upload service account cannot create media objects"
grep -Fq 'docs/repo-media.md' "$README" \
  || fail "README does not point at the repo media onboarding doc"
grep -Fq 'projects/650290825745/locations/global/workloadIdentityPools/repo-media/providers/github' "$ONBOARD" \
  || fail "onboarding doc is missing the public upload Workload Identity provider"
grep -Fq 'repo-media@vk-platform-engineering.iam.gserviceaccount.com' "$ONBOARD" \
  || fail "onboarding doc is missing the public upload service account"
grep -Fq 'actions/checkout@v7' "$ONBOARD" \
  || fail "onboarding doc still uses a checkout action that cannot fetch SHA-256 repos"
grep -Eq 'BEGIN (RSA |OPENSSH |PRIVATE)|"type": "service_account"|BILLING_ACCOUNT_ID=[0-9A-Z]' "$README" "$ONBOARD" \
  && fail "public docs contain a credential or billing account ID"

echo "ok repo media onboarding stays public and key-free"
