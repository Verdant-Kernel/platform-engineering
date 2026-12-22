#!/usr/bin/env bash
# Keep Tofu plan/apply text off the public job log until it is checked.
set -euo pipefail

assert_plan_redacted() {
  local plan="${1:-}"
  local secret value list err
  if [ ! -f "$plan" ]; then
    echo "Plan $plan is missing." >&2
    exit 1
  fi
  # Publishing state JSON would leak the same values as the binary plan.
  if grep -q '"terraform_version"' "$plan" && grep -q '"resources"' "$plan"; then
    echo "Published plan $plan looks like Tofu state." >&2
    exit 1
  fi

  # shortcut: Secret Manager is unused until this project stores a secret;
  # grant platform-cd secretAccessor when the first secret is created.
  err="$(mktemp)"
  if ! list="$(
    CLOUDSDK_CORE_DISABLE_PROMPTS=1 gcloud secrets list \
      --project="${GCP_PROJECT_ID:?}" \
      --format='value(name)' \
      --quiet 2>"$err"
  )"; then
    if grep -Eq 'Secret Manager API has not been used|SERVICE_DISABLED|secretmanager.googleapis.com' "$err"; then
      rm -f "$err"
      return 0
    fi
    cat "$err" >&2
    rm -f "$err"
    exit 1
  fi
  rm -f "$err"

  while IFS= read -r secret; do
    [ -n "$secret" ] || continue
    value="$(
      CLOUDSDK_CORE_DISABLE_PROMPTS=1 gcloud secrets versions access latest \
        --secret="$secret" \
        --project="$GCP_PROJECT_ID" \
        --quiet
    )"
    if [ -z "$value" ]; then
      echo "Secret $secret has an empty latest version." >&2
      exit 1
    fi
    if grep -F -q -- "$value" "$plan"; then
      echo "Published plan contains the value of $secret." >&2
      exit 1
    fi
  done <<< "$list"
}

# Run a command with stdout/stderr in a private log. Print the log only after
# the redaction check passes, including when the command failed.
run_checked() {
  local log="$1"
  shift
  local status=0
  set +e
  "$@" >"$log" 2>&1
  status=$?
  set -e
  if ! assert_plan_redacted "$log"; then
    echo "Command log $log contains a secret or Tofu state and was not published." >&2
    exit 1
  fi
  cat "$log"
  return "$status"
}

case "${1:-}" in
  assert-plan-redacted) assert_plan_redacted "${2:-}" ;;
  run-checked)
    shift
    run_checked "$@"
    ;;
  *)
    echo "usage: $0 {assert-plan-redacted <file>|run-checked <logfile> <command...>}" >&2
    exit 1
    ;;
esac
