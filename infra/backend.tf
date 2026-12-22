terraform {
  backend "gcs" {
    bucket = "verdantkernel-platform-engineering-tfstate"
    prefix = "platform-engineering/state"
  }
}
