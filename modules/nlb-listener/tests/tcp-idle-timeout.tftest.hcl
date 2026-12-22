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

run "tcp_default" {
  command = plan

  assert {
    condition     = output.tcp_idle_timeout == 350
    error_message = "TCP listeners must default to 350 seconds."
  }
}

run "tcp_override" {
  command = plan

  variables {
    tcp_idle_timeout = 420
  }

  assert {
    condition     = output.tcp_idle_timeout == 420
    error_message = "TCP listeners must use the configured timeout."
  }
}

run "tcp_udp_omitted" {
  command = plan

  variables {
    protocol = "TCP_UDP"
  }

  assert {
    condition     = output.tcp_idle_timeout == null
    error_message = "TCP_UDP listeners must not report a TCP timeout."
  }
}

run "tcp_udp_override" {
  command = plan

  variables {
    protocol         = "TCP_UDP"
    tcp_idle_timeout = 420
  }

  expect_failures = [var.tcp_idle_timeout]
}

run "tcp_out_of_range" {
  command = plan

  variables {
    tcp_idle_timeout = 6001
  }

  expect_failures = [var.tcp_idle_timeout]
}
