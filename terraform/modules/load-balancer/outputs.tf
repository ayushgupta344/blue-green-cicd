output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = aws_lb.main.arn
}

output "alb_arn_suffix" {
  description = "ARN suffix of the ALB for CloudWatch metrics"
  value       = aws_lb.main.arn_suffix
}

output "alb_dns_name" {
  description = "Public DNS name of the Application Load Balancer"
  value       = aws_lb.main.dns_name
}

output "alb_listener_arn" {
  description = "ARN of the HTTP listener"
  value       = aws_lb_listener.http.arn
}

output "blue_target_group_arn" {
  description = "ARN of the Blue target group"
  value       = aws_lb_target_group.blue.arn
}

output "blue_target_group_name" {
  description = "Name of the Blue target group"
  value       = aws_lb_target_group.blue.name
}

output "blue_target_group_arn_suffix" {
  description = "ARN suffix of the Blue target group for CloudWatch metrics"
  value       = aws_lb_target_group.blue.arn_suffix
}

output "green_target_group_arn" {
  description = "ARN of the Green target group"
  value       = aws_lb_target_group.green.arn
}

output "green_target_group_name" {
  description = "Name of the Green target group"
  value       = aws_lb_target_group.green.name
}

output "green_target_group_arn_suffix" {
  description = "ARN suffix of the Green target group for CloudWatch metrics"
  value       = aws_lb_target_group.green.arn_suffix
}
