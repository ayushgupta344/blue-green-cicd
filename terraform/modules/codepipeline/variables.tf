variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
}

variable "codepipeline_role_arn" {
  description = "IAM role ARN for CodePipeline"
  type        = string
}

variable "artifact_bucket_name" {
  description = "S3 artifact bucket name"
  type        = string
}

variable "github_connection_arn" {
  description = "Existing AWS CodeConnections ARN for GitHub"
  type        = string
}

variable "create_github_connection" {
  description = "Whether Terraform should create a new CodeConnections GitHub connection instead of using github_connection_arn"
  type        = bool
  default     = false
}

variable "github_repository" {
  description = "GitHub repository in owner/repo format"
  type        = string
}

variable "github_branch" {
  description = "GitHub branch monitored by CodePipeline"
  type        = string
}

variable "codebuild_project_name" {
  description = "CodeBuild project name"
  type        = string
}

variable "codedeploy_app_name" {
  description = "CodeDeploy application name"
  type        = string
}

variable "codedeploy_deployment_group_name" {
  description = "CodeDeploy deployment group name"
  type        = string
}

variable "approval_sns_topic_arn" {
  description = "SNS topic ARN for manual approval notifications"
  type        = string
}
