output "terraform_state_bucket" {
  description = "S3 bucket storing Terraform state"
  value       = aws_s3_bucket.terraform_state.id
}

output "terraform_state_region" {
  description = "Region containing the Terraform state bucket"
  value       = var.aws_region
}
