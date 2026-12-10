locals {
    name_prefix = "${var.project_name}-${var.environment}"
    common_tags = {
        Project     = var.project_name
        Environment = var.environment
        ManagedBy   = "Terraform"
    }
}

# --- 1. Private S3 Origin Bucket ---
resource "aws_s3_bucket" "frontend" {
    bucket_prefix = "${local.name_prefix}-web-"
    force_destroy = var.environment != "prod"
    tags         = local.common_tags
}

resource "aws_s3_bucket_public_access_block" "frontend" {
    bucket = aws_s3_bucket.frontend.id
    block_public_acls       = true
    block_public_policy     = true
    ignore_public_acls      = true
    restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "frontend" {
    bucket = aws_s3_bucket.frontend.id
    rule {
        apply_server_side_encryption_by_default {
            sse_algorithm = "AES256"
        }
    }
}

# --- 2. Cloufront OAC + Security Headers Policy + Distribution ---
resource "aws_cloudfront_origin_access_control" "oac" {
    name = "${local.name_prefix}-oac"
    origin_access_control_origin_type = "s3"
    signing_behavior                  = "always"
    signing_protocol                  = "sigv4"
}
 
resource "aws_cloudfront_response_headers_policy" "security_headers" {
    name = "${local.name_prefix}-security-headers"
    security_headers_config {
        content_type_options {
            override = true
        }
        frame_options {
            override = true
            frame_option = "DENY"
        }
        strict_transport_security {
            override = true
            access_control_max_age_sec = 31536000
            include_subdomains         = true
            preload                    = true
        }
    }
}

resource "aws_cloudfront_distribution" "cdn" {
    enabled             = true
    default_root_object = "index.html"
    price_class         = var.cloudfront_price_class
    tags               = local.common_tags

    origin {
        domain_name = aws_s3_bucket.frontend.bucket_regional_domain_name
        origin_id   = "s3Origin"
        origin_access_control_id = aws_cloudfront_origin_access_control.oac.id
    }

    default_cache_behavior {
        target_origin_id = "s3Origin"
        viewer_protocol_policy = "redirect-to-https"
        allowed_methods  = ["GET", "HEAD"]
        cached_methods   = ["GET", "HEAD"]
        cache_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6" # CachingOptimized
        response_headers_policy_id = aws_cloudfront_response_headers_policy.security_headers.id
    }

    restrictions {
        geo_restriction {
            restriction_type = "none"
        }
    }

    viewer_certificate {
        cloudfront_default_certificate = true
    }
}

# --- 3. Python Lambda + API Gateway HTTP API ---
data "archive_file" "lambda_zip" {
    type        = "zip"
    source_file  = "${path.root}/../../src/handler.py"
    output_path  = "${path.module}/lambda.zip" 
}

resource "aws_iam_role" "lambda_exec" {
    name = "${local.name_prefix}-lambda-role"
    assume_role_policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Action = "sts:AssumeRole"
                Effect = "Allow"
                Principal = {
                    Service = "https://amazonaws.com"
                }
            }
        ]
    })
}

resource "aws_iam_role_policy_attachment" "lambda_logs" {
    role = aws_iam_role.lambda_exec.name
    policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_lambda_function" "api" {
    function_name = "${local.name_prefix}-api"
    role          = aws_iam_role.lambda_exec.arn
    handler       = "handler.lambda_handler"
    runtime       = "python3.9"
    memory_size   = var.lambda_memory_mb
    filename      = data.archive_file.lambda_zip.output_path
    source_code_hash = data.archive_file.lambda_zip.output_base64sha256
    tags = local.common_tags

    environment {
        variables = {
            ENVIRONMENT = var.environment
        }
    }
}

resource "aws_apigatewayv2_api" "http_api" {
    name          = "${local.name_prefix}-http-api"
    protocol_type = "HTTP"
    tags          = local.common_tags
}

resource "aws_apigatewayv2_integration" "lambda"{
    api_id = aws_apigatewayv2_api.http_api.id
    integration_type = "AWS_PROXY"
    integration_uri  = aws_lambda_function.api.invoke_arn
    payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "lambda_route" {
    api_id    = aws_apigatewayv2_api.http_api.id
    route_key = "ANY /{proxy+}"
    target    = "integrations/${aws_apigatewayv2_integration.lambda.id}"
}

resource "aws_apigatewayv2_stage" "default" {
    api_id      = aws_apigatewayv2_api.http_api.id
    name        = "$default"
    auto_deploy = true
}

resource "aws_lambda_permission" "apigw" {
    statement_id  = "AllowAPIGatewayInvoke"
    action        = "lambda:InvokeFunction"
    function_name = aws_lambda_function.api.function_name
    principal     = "https://amazonaws.com"
    source_arn    = "${aws_apigatewayv2_api.http_api.execution_arn}/*/*"
}