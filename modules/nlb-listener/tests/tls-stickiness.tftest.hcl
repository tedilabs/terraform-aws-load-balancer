mock_provider "aws" {}

variables {
  region                    = "us-east-1"
  telemetry                 = { enabled = false }
  resource_group            = { enabled = false }
  load_balancer             = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/net/example/0123456789abcdef"
  port                      = 443
  protocol                  = "TLS"
  tls                       = { certificate = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012" }
  default_action_type       = "WEIGHTED_FORWARD"
  default_action_parameters = { targets = [{ target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }] }
}

run "tls_without_stickiness" {
  command = plan

  assert {
    condition     = length(aws_lb_listener.this.default_action[0].forward[0].stickiness) == 0
    error_message = "TLS listeners must omit the stickiness block."
  }
}

run "reject_tls_stickiness" {
  command = plan

  variables {
    default_action_parameters = {
      targets             = [{ target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
      stickiness_duration = 3600
    }
  }

  expect_failures = [var.default_action_parameters]
}

run "tcp_stickiness" {
  command = plan

  variables {
    protocol = "TCP"
    tls      = {}
    default_action_parameters = {
      targets             = [{ target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
      stickiness_duration = 3600
    }
  }

  assert {
    condition     = output.default_action.weighted_forward.stickiness.enabled && output.default_action.weighted_forward.stickiness.duration == 3600
    error_message = "TCP listeners must retain the configured stickiness duration."
  }
}
