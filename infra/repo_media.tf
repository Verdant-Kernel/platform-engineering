resource "google_storage_bucket" "repo_media" {
  name                        = var.repo_media_bucket_name
  location                    = "US-EAST1"
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "inherited"

  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      age = 180
    }
  }
}

resource "google_storage_bucket_iam_member" "repo_media_public_read" {
  bucket = google_storage_bucket.repo_media.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
}

resource "google_service_account" "repo_media" {
  account_id   = "repo-media"
  display_name = "Verdant Kernel repo media upload"
}

resource "google_iam_workload_identity_pool" "repo_media" {
  workload_identity_pool_id = "repo-media"
  display_name              = "Repo media upload"
}

resource "google_iam_workload_identity_pool_provider" "repo_media" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.repo_media.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  display_name                       = "GitHub"
  attribute_mapping = {
    # Immutable GitHub sub can exceed google.subject's 127-byte limit.
    "google.subject"                = "assertion.repository_id"
    "attribute.repository_owner_id" = "assertion.repository_owner_id"
  }
  # Pin the immutable org ID so a renamed or recycled org name cannot upload.
  attribute_condition = "assertion.repository_owner_id == \"${var.github_owner_id}\""
  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account_iam_member" "repo_media_wif" {
  service_account_id = google_service_account.repo_media.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.repo_media.name}/attribute.repository_owner_id/${var.github_owner_id}"
}

resource "google_storage_bucket_iam_member" "repo_media_upload" {
  bucket = google_storage_bucket.repo_media.name
  role   = "roles/storage.objectCreator"
  member = "serviceAccount:${google_service_account.repo_media.email}"
}

# gcloud storage cp reads bucket metadata before it writes an object.
resource "google_storage_bucket_iam_member" "repo_media_upload_bucket" {
  bucket = google_storage_bucket.repo_media.name
  role   = "roles/storage.legacyBucketReader"
  member = "serviceAccount:${google_service_account.repo_media.email}"
}
