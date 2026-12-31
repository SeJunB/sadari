terraform {
  backend "gcs" {
    bucket = "sadari-prod-982036785284-tfstate"
    prefix = "environments/prod"
  }
}
