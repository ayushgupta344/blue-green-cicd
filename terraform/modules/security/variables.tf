
variable "vpc_id" {
  description = "VPC ID where security groups will be created"
  type        = string
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "app_port" {
  description = "Port on which the Node.js application runs"
  type        = number
  default     = 3000
}
