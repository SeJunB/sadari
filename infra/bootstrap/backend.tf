terraform {
  backend "gcs" {
    bucket = "sadari-dev-56ece-tfstate"
    prefix = "bootstrap"
  }
}
