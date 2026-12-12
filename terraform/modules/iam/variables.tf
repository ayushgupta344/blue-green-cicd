
variable "project_name" {
  description = "Project name used for IAM resource naming"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "artifact_bucket_arn" {
  description = "ARN of the S3 artifact bucket"
  type        = string
}

variable "aws_region" {
  description = "AWS region for scoped IAM permissions"
  type        = string
}

variable "github_connection_arn" {
  description = "ARN of the AWS CodeConnections GitHub connection"
  type        = string
}
