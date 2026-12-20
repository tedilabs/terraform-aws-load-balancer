mock_provider "aws" {}

variables {
  region                    = "us-east-1"
  telemetry                 = { enabled = false }
  resource_group            = { enabled = false }
  load_balancer             = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/net/example/0123456789abcdef"
  port                      = 443
  protocol                  = "TLS"
  tls                       = { certificate = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012" }
  default_action_type       = "FORWARD"
  default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }
}

run "preserve_certificate_keys" {
  command = plan

  variables {
    tls = {
      certificate                    = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012"
      additional_certificates        = ["arn:aws:acm:us-east-1:876543219012:certificate/12345678-1234-1234-1234-123456789012"]
      additional_certificates_by_key = { api = "arn:aws:acm:us-east-1:444455559012:certificate/12345678-1234-1234-1234-123456789012" }
    }
  }

  assert {
    condition = (
      aws_lb_listener_certificate.this[one(var.tls.additional_certificates)].certificate_arn == one(var.tls.additional_certificates) &&
      aws_lb_listener_certificate.this["api"].certificate_arn == var.tls.additional_certificates_by_key.api
    )
    error_message = "Existing attachments must keep their ARN keys alongside named attachments."
  }
}

run "reject_duplicate_certificates" {
  command = plan

  variables {
    tls = {
      certificate                    = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012"
      additional_certificates        = ["arn:aws:acm:us-east-1:876543219012:certificate/12345678-1234-1234-1234-123456789012"]
      additional_certificates_by_key = { api = "arn:aws:acm:us-east-1:876543219012:certificate/12345678-1234-1234-1234-123456789012" }
    }
  }

  expect_failures = [var.tls]
}
