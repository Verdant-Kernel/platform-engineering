terraform {
  backend "gcs" {
    bucket = "vk-platform-engineering-tfstate"
    prefix = "platform-engineering/state"
  }
}
