variable "project_name" {
  description = "Base name for resources."
  type        = string
}

variable "environment" {
  description = "Environment name (e.g., dev, test, prod)."
  type        = string
  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "Environment name must be one of: dev, test, prod."
  }
}

variable "lambda_memory_mb" {
  description = "Memory allocated to the Lambda function (in MB)."
  type        = number
  default     = 128
}

variable "cloudfront_price_class" {
  description = "CloudFront price class to use."
  type        = string
  default     = "PriceClass_100"
  validation {
    condition     = contains(["PriceClass_100", "PriceClass_200", "PriceClass_All"], var.cloudfront_price_class)
    error_message = "CloudFront price class must be one of: PriceClass_100, PriceClass_200, PriceClass_All."
  }
}