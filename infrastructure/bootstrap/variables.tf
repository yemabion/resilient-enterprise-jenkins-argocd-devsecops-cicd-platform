variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = "Globally unique Terraform state bucket name"
  type        = string
  default     = "secure-gitops-tfstate-581237505507-us-east-1"
}
