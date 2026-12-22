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
