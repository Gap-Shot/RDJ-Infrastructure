output "alerts_topic_arn" {
  description = "ARN of this environment's alerts topic. Later alarms send here."
  value       = aws_sns_topic.alerts.arn
}
