mock_provider "aws" {}

variables {
  region              = "us-east-1"
  telemetry           = { enabled = false }
  resource_group      = { enabled = false }
  load_balancer       = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/example/0123456789abcdef"
  port                = 80
  protocol            = "HTTP"
  default_action_type = "FIXED_RESPONSE"
}

run "unencrypted_listener" {
  command = plan
}

run "missing_certificate" {
  command = plan

  variables {
    protocol = "HTTPS"
  }

  expect_failures = [var.tls]
}

run "blank_certificate" {
  command = plan

  variables {
    protocol = "HTTPS"
    tls      = { certificate = "  " }
  }

  expect_failures = [var.tls]
}

run "default_certificate" {
  command = plan

  variables {
    protocol = "HTTPS"
    tls      = { certificate = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012" }
  }

  assert {
    condition     = output.tls.certificate == var.tls.certificate
    error_message = "The listener must use the configured default certificate."
  }
}
