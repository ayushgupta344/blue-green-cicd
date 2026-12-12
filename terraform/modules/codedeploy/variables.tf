variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
}

variable "codedeploy_role_arn" {
  description = "IAM service role ARN for CodeDeploy"
  type        = string
}

variable "autoscaling_group_name" {
  description = "Initial Auto Scaling Group name for Blue/Green replacement"
  type        = string
}

variable "alb_listener_arn" {
  description = "ALB HTTP listener ARN for traffic switching"
  type        = string
}

variable "blue_target_group_name" {
  description = "Name of the Blue target group"
  type        = string
}

variable "green_target_group_name" {
  description = "Name of the Green target group"
  type        = string
}
