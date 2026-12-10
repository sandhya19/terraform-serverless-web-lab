variables {
    environment = "dev"
    lambda_memory_mb = 128
}

run "verify_https_and_private_s3" {
    command = plan

    assert {
        condition     = module.web.viewer_protocol_policy == "redirect-to-https"
        error_message = "CDN must redirect HTTP to HTTPS"
    }

    assert {
        condition     = module.web.s3_public_access_blocked == true
        error_message = "S3 frontend bucket must block all public access"
    }
}

run "reject_invalid_environment" {
    command = plan

    variables {
        environment = "staging-invalid"
    }
    
    expect_failures = [
        var.environment
    ]
   
}