
output "artifact_bucket_name" {
  description = "S3 artifact bucket name"
  value       = aws_s3_bucket.artifacts.bucket
}

output "artifact_bucket_arn" {
  description = "S3 artifact bucket ARN"
  value       = aws_s3_bucket.artifacts.arn
}
