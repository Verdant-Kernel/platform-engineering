# Onboard a Verdant Kernel repo to repo media

Store pull request, issue, and documentation binaries in `vk-repo-media` instead of git. Every object is world-readable and is deleted 180 days after upload, so upload only files that are safe to publish.

Object keys follow:

```text
<repo>/<context>/<YYYYMMDD-HHMMSS>-<filename>
```

Examples:

- `groop/pr-38/20261222-194400-after.png`
- `groop/issue-42/20261222-194400-repro.png`

The public URL is:

```text
https://storage.googleapis.com/vk-repo-media/<object-key>
```

Any repository in the `Verdant-Kernel` organization can publish to `vk-repo-media` from GitHub Actions after this stack is applied. Federation uses the public identifiers below. Do not create or store a service-account JSON key.

| Setting | Value |
| :--- | :--- |
| GCP project | `vk-platform-engineering` |
| Workload Identity provider | `projects/650290825745/locations/global/workloadIdentityPools/repo-media/providers/github` |
| Upload service account | `repo-media@vk-platform-engineering.iam.gserviceaccount.com` |

In the consuming repository, add a workflow job with `id-token: write`. Replace `groop` and the object key with that repository's name and context:

```yaml
permissions:
  contents: read
  id-token: write

jobs:
  upload-media:
    runs-on: ubuntu-latest
    steps:
      # v7 is required: Verdant Kernel repos use SHA-256 object IDs, which checkout@v4 cannot fetch.
      - uses: actions/checkout@v7
      - uses: google-github-actions/auth@v3
        with:
          project_id: vk-platform-engineering
          workload_identity_provider: projects/650290825745/locations/global/workloadIdentityPools/repo-media/providers/github
          service_account: repo-media@vk-platform-engineering.iam.gserviceaccount.com
      - uses: google-github-actions/setup-gcloud@v3
      - name: Upload repo media
        run: |
          key="groop/pr-38/$(date -u +%Y%m%d-%H%M%S)-after.png"
          gcloud storage cp after.png "gs://vk-repo-media/${key}"
          echo "https://storage.googleapis.com/vk-repo-media/${key}"
```

A project owner can still upload from a local `gcloud` session:

```bash
gcloud storage cp after.png gs://vk-repo-media/groop/pr-38/20261222-194400-after.png
```
