provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "Secure-GitOps-Platform"
      Environment = "Development"
      ManagedBy   = "Terraform"
    }
  }
}
