output "project_id" {
  value = var.project_id
}

output "repo_media_bucket_name" {
  value = google_storage_bucket.repo_media.name
}

output "repo_media_base_url" {
  value = "https://storage.googleapis.com/${google_storage_bucket.repo_media.name}"
}

output "repo_media_service_account" {
  value = google_service_account.repo_media.email
}

output "repo_media_workload_identity_provider" {
  value = "${google_iam_workload_identity_pool.repo_media.name}/providers/${google_iam_workload_identity_pool_provider.repo_media.workload_identity_pool_provider_id}"
}
