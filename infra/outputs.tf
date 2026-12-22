output "project_id" {
  value = var.project_id
}

output "repo_media_bucket_name" {
  value = google_storage_bucket.repo_media.name
}

output "repo_media_base_url" {
  value = "https://storage.googleapis.com/${google_storage_bucket.repo_media.name}"
}
