terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }
}

provider "aws" {
  region = "eu-west-2"
}

module "web" {
  source = "../../modules/serverless-web"
  project_name = "tf-serverless-web-demo"
  environment = var.environment
  lambda_memory_mb = var.lambda_memory_mb
}

output "cdn_url" {
  value = "https://${module.web.cloudfront_domain}"
}
output "api_endpoint" {
  value = "https://${module.web.api_endpoint}/health"
}