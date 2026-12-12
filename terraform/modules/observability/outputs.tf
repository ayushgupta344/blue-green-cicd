output "app_log_group_name" {
  description = "CloudWatch Log Group for application and CodeDeploy logs"
  value       = aws_cloudwatch_log_group.application.name
}

output "sns_topic_arn" {
  description = "SNS topic ARN for manual approvals and CloudWatch alarms"
  value       = aws_sns_topic.notifications.arn
}
