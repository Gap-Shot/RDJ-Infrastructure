variable "env" {
  description = "Environment name (dev or prod), used in resource names."
  type        = string
}

variable "alert_email" {
  description = "Where alerts, budget warnings and cost anomalies are emailed."
  type        = string
  sensitive   = true # plans print "(sensitive value)", so CI logs stay clean

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "alert_email must be an email address."
  }
}

# The budget and Cost Anomaly Detection belong to the whole AWS account, not
# to one environment. Exactly one environment (prod) turns this on; the
# others leave it off, or they'd try to create the same things twice.
variable "create_account_resources" {
  description = "Create the account-wide budget and Cost Anomaly Detection (prod only)."
  type        = bool
  default     = false
}

variable "monthly_budget_usd" {
  description = "Monthly budget for the whole account, in US dollars."
  type        = number
  default     = 10
}

variable "anomaly_alert_usd" {
  description = "Email about a cost anomaly once its impact reaches this many US dollars."
  type        = number
  default     = 5
}
