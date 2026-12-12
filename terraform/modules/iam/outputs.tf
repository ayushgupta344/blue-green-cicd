
output "ec2_role_arn" {
  description = "IAM role ARN for EC2 instances"
  value       = aws_iam_role.ec2.arn
}

output "ec2_instance_profile_name" {
  description = "Instance profile name for EC2"
  value       = aws_iam_instance_profile.ec2.name
}

output "codebuild_role_arn" {
  description = "IAM role ARN for CodeBuild"
  value       = aws_iam_role.codebuild.arn
}

output "codedeploy_role_arn" {
  description = "IAM role ARN for CodeDeploy"
  value       = aws_iam_role.codedeploy.arn
}

output "codepipeline_role_arn" {
  description = "IAM role ARN for CodePipeline"
  value       = aws_iam_role.codepipeline.arn
}
