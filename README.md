# Verdant Kernel platform engineering

Shared Verdant Kernel platform tooling. GCP infrastructure lives here now; templates and CLIs come later.

## Bootstrap GCP

From the repo root, after installing the Google Cloud SDK:

```bash
./scripts/gcp-bootstrap-wizard.sh
```

The wizard walks through `gcloud auth login`, Application Default Credentials, and choosing a billing account. It writes `BILLING_ACCOUNT_ID` to `.env`, then runs the idempotent bootstrap:

```bash
./scripts/bootstrap.sh
```

Copy `.env.example` to `.env` if you want to set `BILLING_ACCOUNT_ID` yourself. Bootstrap uses the active gcloud user session and never creates service-account JSON keys.
