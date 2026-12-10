output "cloudfront_domain" {
    value       = aws_cloudfront_distribution.cdn.domain_name
    description = "The domain name of the CloudFront distribution."
}

output "api_endpoint" {
    value       = aws_apigatewayv2_api.http_api.api_endpoint
    description = "The endpoint URL of the API Gateway HTTP API."
}

output "viewer_protocol_policy" {
    value       = aws_cloudfront_distribution.cdn.default_cache_behavior[0].viewer_protocol_policy
    description = "The viewer protocol policy of the CloudFront distribution."
}

output "s3_public_access_blocked" {
    value       = aws_s3_bucket_public_access_block.frontend.block_public_acls && aws_s3_bucket_public_access_block.frontend.block_public_policy
    description = "The S3 bucket policy that blocks public access."
}