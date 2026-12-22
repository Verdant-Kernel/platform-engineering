variable "project_id" {
  type    = string
  default = "vk-platform-engineering"
}

variable "region" {
  type    = string
  default = "us-east1"
}

variable "repo_media_bucket_name" {
  type    = string
  default = "vk-repo-media"
}

variable "github_owner_id" {
  type        = string
  description = "Immutable GitHub organization ID for Verdant-Kernel."
  default     = "371164811"
}
