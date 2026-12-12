output "codepipeline_name" {
  description = "Name of the AWS CodePipeline"
  value       = aws_codepipeline.main.name
}

output "codepipeline_arn" {
  description = "ARN of the AWS CodePipeline"
  value       = aws_codepipeline.main.arn
}

output "github_connection_arn" {
  description = "Effective GitHub CodeConnections ARN used by the pipeline"
  value       = local.effective_connection_arn
}
