variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "alb_arn_suffix" {
  description = "ALB ARN suffix for CloudWatch metrics"
  type        = string
}

variable "blue_target_group_arn_suffix" {
  description = "Blue target group ARN suffix"
  type        = string
}

variable "green_target_group_arn_suffix" {
  description = "Green target group ARN suffix"
  type        = string
}

variable "notification_email" {
  description = "Optional email address to subscribe to SNS approval and alarm notifications"
  type        = string
  default     = ""
}
