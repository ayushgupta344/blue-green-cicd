
output "vpc_id" {
  description = "ID of the project VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value = [
    aws_subnet.public_a.id,
    aws_subnet.public_b.id
  ]
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value = [
    aws_subnet.private_a.id,
    aws_subnet.private_b.id
  ]
}

output "availability_zones" {
  description = "Availability Zones used by the project"
  value = [
    aws_subnet.public_a.availability_zone,
    aws_subnet.public_b.availability_zone
  ]
}

output "artifact_bucket_name" {
  description = "S3 bucket used for CI/CD artifacts"
  value       = module.s3.artifact_bucket_name
}

output "artifact_bucket_arn" {
  description = "S3 artifact bucket ARN"
  value       = module.s3.artifact_bucket_arn
}

output "ec2_instance_profile_name" {
  description = "EC2 instance profile"
  value       = module.iam.ec2_instance_profile_name
}

output "ec2_role_arn" {
  description = "EC2 IAM role ARN"
  value       = module.iam.ec2_role_arn
}

output "codebuild_role_arn" {
  description = "CodeBuild IAM role ARN"
  value       = module.iam.codebuild_role_arn
}

output "codedeploy_role_arn" {
  description = "CodeDeploy IAM role ARN"
  value       = module.iam.codedeploy_role_arn
}

output "codepipeline_role_arn" {
  description = "CodePipeline IAM role ARN"
  value       = module.iam.codepipeline_role_arn
}

output "alb_security_group_id" {
  description = "ALB security group ID"
  value       = module.security.alb_security_group_id
}

output "app_security_group_id" {
  description = "Application EC2 security group ID"
  value       = module.security.app_security_group_id
}

output "alb_dns_name" {
  description = "Public URL (DNS name) of the Application Load Balancer"
  value       = module.load_balancer.alb_dns_name
}

output "alb_url" {
  description = "HTTP endpoint of the DeployVision Application Load Balancer"
  value       = "http://${module.load_balancer.alb_dns_name}"
}

output "blue_target_group_name" {
  description = "Name of the Blue ALB target group"
  value       = module.load_balancer.blue_target_group_name
}

output "green_target_group_name" {
  description = "Name of the Green ALB target group"
  value       = module.load_balancer.green_target_group_name
}

output "autoscaling_group_name" {
  description = "Initial EC2 Auto Scaling Group name"
  value       = module.compute.autoscaling_group_name
}

output "codedeploy_app_name" {
  description = "CodeDeploy application name"
  value       = module.codedeploy.codedeploy_app_name
}

output "codedeploy_deployment_group_name" {
  description = "CodeDeploy Blue/Green deployment group name"
  value       = module.codedeploy.codedeploy_deployment_group_name
}

output "codebuild_project_name" {
  description = "CodeBuild project name"
  value       = module.codebuild.codebuild_project_name
}

output "codepipeline_name" {
  description = "CodePipeline name"
  value       = module.codepipeline.codepipeline_name
}

output "github_connection_arn" {
  description = "GitHub CodeConnections ARN used by CodePipeline"
  value       = module.codepipeline.github_connection_arn
}

output "app_log_group_name" {
  description = "CloudWatch Log Group for application and deployment logs"
  value       = module.observability.app_log_group_name
}

output "codebuild_log_group_name" {
  description = "CloudWatch Log Group for CodeBuild logs"
  value       = module.codebuild.codebuild_log_group_name
}

output "notifications_sns_topic_arn" {
  description = "SNS topic ARN for manual approval and CloudWatch alarms"
  value       = module.observability.sns_topic_arn
}
