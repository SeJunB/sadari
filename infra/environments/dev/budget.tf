terraform {
  required_providers {
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "8.12.0"
    }
    google = {
      source  = "hashicorp/google"
      version = ">= 7, < 9"
    }
  }
}

provider "google" {
  project               = "sadari-dev-56ece"
  billing_project       = "sadari-dev-56ece"
  user_project_override = true
}

variable "billing_account" { type = string }
variable "alert_email" {
  type      = string
  sensitive = true
}

resource "google_monitoring_notification_channel" "email" {
  display_name = "Outlook Email Address"
  type         = "email"
  labels       = { email_address = var.alert_email }
  lifecycle { prevent_destroy = true }
}

# Preserve the existing account-wide budget, including default recipients.
resource "google_billing_budget" "monthly" {
  billing_account = var.billing_account
  display_name    = "$5 Monthly Budget Alert"
  budget_filter {
    calendar_period        = "MONTH"
    credit_types_treatment = "INCLUDE_ALL_CREDITS"
  }
  amount {
    specified_amount {
      currency_code = "USD"
      units         = "5"
    }
  }
  dynamic "threshold_rules" {
    for_each = [0.5, 0.9, 1, 1.5]
    content {
      threshold_percent = threshold_rules.value
      spend_basis       = "CURRENT_SPEND"
    }
  }
  all_updates_rule {
    monitoring_notification_channels = [google_monitoring_notification_channel.email.name]
    disable_default_iam_recipients   = false
  }
  lifecycle { prevent_destroy = true }
}
