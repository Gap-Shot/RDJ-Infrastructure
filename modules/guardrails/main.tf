# ---------------------------------------------------------------------------
# Per environment: the alerts topic. Every alarm in later phases sends here.
# ---------------------------------------------------------------------------

# Left unencrypted on purpose. CloudWatch alarms can't publish to a topic
# encrypted with the AWS-managed aws/sns key, and a customer-managed key
# costs $1 a month. The messages are alert text, nothing secret.
resource "aws_sns_topic" "alerts" {
  name = "rdj-alerts-${var.env}"
}

# Email subscriptions start as "pending confirmation": SNS sends a link and
# delivers nothing until it's clicked. Confirm within 3 days. Terraform can't
# delete a subscription nobody confirmed.
resource "aws_sns_topic_subscription" "alerts_email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# ---------------------------------------------------------------------------
# Account-wide: only created where create_account_resources is true (prod).
# count = 1 creates the resource, count = 0 leaves it out, and either way it
# becomes a list, so it's referred to as aws_..._name[0].
# ---------------------------------------------------------------------------

resource "aws_budgets_budget" "monthly" {
  count = var.create_account_resources ? 1 : 0

  name        = "rdj-monthly"
  budget_type = "COST"
  # AWS reports amounts back as "10.0"; writing them the same way keeps
  # plans clean.
  limit_amount = format("%.1f", var.monthly_budget_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  # Half the month's budget spent.
  notification {
    notification_type          = "ACTUAL"
    comparison_operator        = "GREATER_THAN"
    threshold                  = 50
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = [var.alert_email]
  }

  # All of it spent.
  notification {
    notification_type          = "ACTUAL"
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = [var.alert_email]
  }

  # On course to go over by the end of the month.
  notification {
    notification_type          = "FORECASTED"
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = [var.alert_email]
  }
}

# AWS created this monitor and the subscription below by itself, and an
# account can only have one AWS-services monitor, so envs/prod imported both
# rather than creating new ones. The names are AWS's, kept to match. In a new
# account, import them the same way before the first apply.
resource "aws_ce_anomaly_monitor" "services" {
  count = var.create_account_resources ? 1 : 0

  name              = "Default-Services-Monitor"
  monitor_type      = "DIMENSIONAL"
  monitor_dimension = "SERVICE"
}

# AWS's default only emails about anomalies of $100 or more and 40% or more,
# which a $10 a month account never reaches. This lowers it to a dollar
# amount that means something here.
resource "aws_ce_anomaly_subscription" "daily" {
  count = var.create_account_resources ? 1 : 0

  name             = "Default-Services-Subscription"
  frequency        = "DAILY" # email can only be DAILY or WEEKLY; IMMEDIATE needs SNS
  monitor_arn_list = [aws_ce_anomaly_monitor.services[0].arn]

  subscriber {
    type    = "EMAIL"
    address = var.alert_email
  }

  threshold_expression {
    dimension {
      key           = "ANOMALY_TOTAL_IMPACT_ABSOLUTE"
      match_options = ["GREATER_THAN_OR_EQUAL"]
      values        = [format("%.1f", var.anomaly_alert_usd)] # "5.0", as AWS reports it
    }
  }
}
