variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment tag"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for application servers"
  type        = string
  default     = "t3.micro"
}

variable "desired_capacity" {
  description = "Desired number of instances in the Auto Scaling Group"
  type        = number
  default     = 1
}

variable "min_size" {
  description = "Minimum number of instances in the Auto Scaling Group"
  type        = number
  default     = 1
}

variable "max_size" {
  description = "Maximum number of instances in the Auto Scaling Group"
  type        = number
  default     = 2
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for EC2 Auto Scaling Group"
  type        = list(string)
}

variable "app_security_group_id" {
  description = "Security group ID for application EC2 instances"
  type        = string
}

variable "ec2_instance_profile_name" {
  description = "IAM instance profile name attached to EC2 instances"
  type        = string
}

variable "blue_target_group_arn" {
  description = "Initial Blue target group ARN attached to the ASG"
  type        = string
}

variable "green_target_group_arn" {
  description = "Green target group ARN for Blue/Green metadata"
  type        = string
}

variable "alb_listener_arn" {
  description = "ALB HTTP listener ARN"
  type        = string
}

variable "app_log_group_name" {
  description = "CloudWatch Log Group name for application and deploy logs"
  type        = string
}
