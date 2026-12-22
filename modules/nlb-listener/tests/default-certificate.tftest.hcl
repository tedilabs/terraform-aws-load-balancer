mock_provider "aws" {}

variables {
  region                    = "us-east-1"
  telemetry                 = { enabled = false }
  resource_group            = { enabled = false }
  load_balancer             = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/net/example/0123456789abcdef"
  port                      = 80
  protocol                  = "TCP"
  default_action_type       = "FORWARD"
  default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }
}

run "unencrypted_listener" {
  command = plan
}

run "missing_certificate" {
  command = plan

  variables {
    protocol = "TLS"
  }

  expect_failures = [var.tls]
}

run "blank_certificate" {
  command = plan

  variables {
    protocol = "TLS"
    tls      = { certificate = "  " }
  }

  expect_failures = [var.tls]
}

run "default_certificate" {
  command = plan

  variables {
    protocol = "TLS"
    tls      = { certificate = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012" }
  }

  assert {
    condition     = output.tls.certificate == var.tls.certificate
    error_message = "The listener must use the configured default certificate."
  }
}
