# AWS set up Cost Anomaly Detection by itself when the account was new: one
# AWS-services monitor and a daily email subscription. An account can only
# have one AWS-services monitor, so instead of creating new ones, these
# blocks bring AWS's into Terraform. Import blocks only work in the root
# module, so they live here, not in modules/guardrails.
#
# Once an apply has imported them they do nothing, and this file can go.

import {
  to = module.guardrails.aws_ce_anomaly_monitor.services[0]
  id = "arn:aws:ce::<account_id>:anomalymonitor/e13d76c7-59aa-40e4-a4cc-9a0236add213"
}

import {
  to = module.guardrails.aws_ce_anomaly_subscription.daily[0]
  id = "arn:aws:ce::<account_id>:anomalysubscription/b287fa9c-2d2f-4948-9b18-1cb174411f16"
}
