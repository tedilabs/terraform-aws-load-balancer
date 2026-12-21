mock_provider "aws" {}

variables {
  region                    = "us-east-1"
  telemetry                 = { enabled = false }
  resource_group            = { enabled = false }
  load_balancer             = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/example/0123456789abcdef"
  port                      = 80
  protocol                  = "HTTP"
  default_action_type       = "FORWARD"
  default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }
}

run "provider_defaults" {
  command = plan

  assert {
    condition     = aws_lb_listener.this.timeouts == null
    error_message = "Omitting listener timeouts must leave provider defaults intact."
  }
}

run "custom_timeouts" {
  command = plan

  variables {
    timeouts = { create = "8m", update = "9m" }
  }

  assert {
    condition     = aws_lb_listener.this.timeouts.create == "8m" && aws_lb_listener.this.timeouts.update == "9m"
    error_message = "Listener timeouts must preserve independent operation settings."
  }
}

run "partial_timeout" {
  command = plan

  variables {
    timeouts = { update = "7m" }
  }

  assert {
    condition     = aws_lb_listener.this.timeouts.create == null && aws_lb_listener.this.timeouts.update == "7m"
    error_message = "An omitted create timeout must still use the provider default."
  }
}
