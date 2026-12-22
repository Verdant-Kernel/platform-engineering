# Verdant Kernel platform engineering

Shared Verdant Kernel platform tooling. GCP infrastructure lives here now; templates, CLIs, and other tooling come later. Domain terms live in [GLOSSARY.md](GLOSSARY.md).

## Bootstrap GCP

From the repo root, after installing the Google Cloud SDK:

```bash
./scripts/gcp-bootstrap-wizard.sh
```

The wizard walks through `gcloud auth login`, Application Default Credentials, and choosing a billing account. It writes `BILLING_ACCOUNT_ID` to `.env`, then runs the idempotent bootstrap. After bootstrap it can run `tofu init` and `tofu apply` once you confirm the world-readable `vk-repo-media` bucket. Apply uses user ADC and never creates service-account JSON keys.

```bash
./scripts/bootstrap.sh
```

Copy `.env.example` to `.env` if you want to set `BILLING_ACCOUNT_ID` yourself. Bootstrap uses the active gcloud user session and never creates service-account JSON keys.

## Apply OpenTofu

Changes land on `main` through a pull request. After CI succeeds on `main`, CD publishes a checked human-readable Tofu plan. The binary plan stays in `gs://vk-platform-engineering-tfstate/cd/<run-id>/tfplan`. Approve the `production` Environment to apply that saved plan.

The first bootstrap can still apply from the wizard or by hand:

```bash
cd infra
tofu init
tofu apply
```

The GCS backend locks natively and that lock is always on. OpenTofu rejects `use_lockfile` on the GCS backend, so `backend.tf` sets only `bucket` and `prefix`.

## Repo media

Store pull request, issue, and documentation binaries in `vk-repo-media` instead of git. Consuming repositories onboard with [docs/repo-media.md](docs/repo-media.md).
