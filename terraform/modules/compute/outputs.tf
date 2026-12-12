output "launch_template_id" {
  description = "ID of the EC2 Launch Template"
  value       = aws_launch_template.app.id
}

output "autoscaling_group_name" {
  description = "Name of the EC2 Auto Scaling Group"
  value       = aws_autoscaling_group.app.name
}

output "autoscaling_group_arn" {
  description = "ARN of the EC2 Auto Scaling Group"
  value       = aws_autoscaling_group.app.arn
}

output "ami_id" {
  description = "Amazon Linux 2023 AMI ID resolved from SSM"
  value       = data.aws_ssm_parameter.al2023_ami.value
}
