
variable "aws_region" {
  description = "AWS region for the project"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Name of the DevOps project"
  type        = string
  default     = "DeployVision"
}

variable "environment" {
  description = "Project environment"
  type        = string
  default     = "development"
}

variable "app_port" {
  description = "Port on which the Node.js application listens"
  type        = number
  default     = 3000
}

variable "instance_type" {
  description = "EC2 instance type for application fleet"
  type        = string
  default     = "t3.micro"
}

variable "desired_capacity" {
  description = "Desired capacity of the Auto Scaling Group"
  type        = number
  default     = 1
}

variable "min_size" {
  description = "Minimum size of the Auto Scaling Group"
  type        = number
  default     = 1
}

variable "max_size" {
  description = "Maximum size of the Auto Scaling Group"
  type        = number
  default     = 2
}

variable "github_connection_arn" {
  description = "Existing AWS CodeConnections ARN for GitHub"
  type        = string
  default     = "arn:aws:codeconnections:ap-south-1:507974150141:connection/ca935bf3-d23e-4069-a0c0-652cbed91034"
}

variable "create_github_connection" {
  description = "Set true only if a new CodeConnections GitHub connection must be created"
  type        = bool
  default     = true
}

variable "github_repository" {
  description = "GitHub repository in owner/repo format"
  type        = string
  default     = "ayushgupta344/blue-green-cicd"
}

variable "github_branch" {
  description = "Production branch monitored by CodePipeline"
  type        = string
  default     = "main"
}

variable "notification_email" {
  description = "Optional email address for manual approval and alarm notifications"
  type        = string
  default     = ""
}
