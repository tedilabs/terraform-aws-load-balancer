mock_provider "aws" {}

variables {
  region              = "us-east-1"
  telemetry           = { enabled = false }
  resource_group      = { enabled = false }
  load_balancer       = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/example/0123456789abcdef"
  port                = 443
  protocol            = "HTTPS"
  tls                 = { certificate = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012" }
  default_action_type = "FIXED_RESPONSE"
}

run "tls_headers_without_mtls" {
  command = plan

  variables {
    rename_tls_request_headers = { X-Amzn-Tls-Version = "X-TLS-Version" }
  }

  assert {
    condition     = aws_lb_listener.this.routing_http_request_x_amzn_tls_version_header_name == "X-TLS-Version"
    error_message = "TLS header renaming should work without mTLS."
  }
}

run "passthrough_certificate_chain" {
  command = plan

  variables {
    mtls                        = { mode = "PASSTHROUGH" }
    rename_mtls_request_headers = { X-Amzn-Mtls-Clientcert = "X-Client-Chain" }
  }

  assert {
    condition     = aws_lb_listener.this.routing_http_request_x_amzn_mtls_clientcert_header_name == "X-Client-Chain"
    error_message = "Passthrough mode should forward the renamed certificate chain header."
  }
}

run "verify_certificate_subject" {
  command = plan

  variables {
    mtls = {
      mode        = "VERIFY"
      trust_store = "arn:aws:elasticloadbalancing:us-east-1:123456789012:truststore/example/0123456789abcdef"
    }
    rename_mtls_request_headers = { X-Amzn-Mtls-Clientcert-Subject = "X-Client-Subject" }
  }

  assert {
    condition     = aws_lb_listener.this.routing_http_request_x_amzn_mtls_clientcert_subject_header_name == "X-Client-Subject"
    error_message = "Verify mode should forward the renamed certificate subject header."
  }
}

run "reject_mtls_headers_for_http" {
  command = plan

  variables {
    protocol                    = "HTTP"
    port                        = 80
    tls                         = {}
    rename_mtls_request_headers = { X-Amzn-Mtls-Clientcert = "X-Client-Chain" }
  }

  expect_failures = [var.rename_mtls_request_headers]
}

run "reject_mtls_headers_when_off" {
  command = plan

  variables {
    mtls                        = { mode = "OFF" }
    rename_mtls_request_headers = { X-Amzn-Mtls-Clientcert = "X-Client-Chain" }
  }

  expect_failures = [var.rename_mtls_request_headers]
}
