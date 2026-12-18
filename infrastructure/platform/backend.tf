terraform {
  backend "s3" {
    bucket       = "secure-gitops-tfstate-581237505507-us-east-1"
    key          = "platform/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
