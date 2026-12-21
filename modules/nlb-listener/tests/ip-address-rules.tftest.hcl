mock_provider "aws" {
  mock_data "aws_lb" {
    defaults = { ip_address_type = "dualstack" }
  }
}

variables {
  region                    = "us-east-1"
  telemetry                 = { enabled = false }
  resource_group            = { enabled = false }
  load_balancer             = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/net/example/0123456789abcdef"
  port                      = 443
  protocol                  = "TCP"
  default_action_type       = "FORWARD"
  default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/default/0123456789abcdef" }
}

run "default_only" {
  command = plan

  assert {
    condition     = length(aws_lb_listener_rule.this) == 0 && length(data.aws_lb.this) == 0
    error_message = "An empty rule map must not create rules or look up the load balancer."
  }
}

run "route_both_families" {
  command = plan

  variables {
    ip_address_rules = { IPV4 = { priority = 10, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/ipv4/0123456789abcdef" }, IPV6 = { priority = 20, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/ipv6/0123456789abcdef" } }
  }

  assert {
    condition = (
      one(one(aws_lb_listener_rule.this["IPV4"].condition).source_ip).ip_address_type == "ipv4" &&
      one(one(aws_lb_listener_rule.this["IPV6"].condition).source_ip).ip_address_type == "ipv6" &&
      output.ip_address_rules["IPV4"].target_group == "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/ipv4/0123456789abcdef" &&
      output.ip_address_rules["IPV6"].target_group == "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/ipv6/0123456789abcdef" &&
      aws_lb_listener.this.default_action[0].target_group_arn == "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/default/0123456789abcdef"
    )
    error_message = "Source IP versions must map to separate destinations while retaining the default action."
  }
}

run "invalid_family" {
  command = plan

  variables {
    ip_address_rules = { OTHER = { priority = 10, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/other/0123456789abcdef" } }
  }

  expect_failures = [var.ip_address_rules]
}

run "reject_duplicate_priority" {
  command = plan

  variables {
    ip_address_rules = { IPV4 = { priority = 10, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/ipv4/0123456789abcdef" }, IPV6 = { priority = 10, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/ipv6/0123456789abcdef" } }
  }

  expect_failures = [var.ip_address_rules]
}

run "reject_quic" {
  command = plan

  variables {
    protocol         = "QUIC"
    ip_address_rules = { IPV4 = { priority = 10, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/ipv4/0123456789abcdef" } }
  }

  expect_failures = [var.ip_address_rules]
}

run "reject_ipv4_load_balancer" {
  command = plan

  override_data {
    target = data.aws_lb.this[0]
    values = { ip_address_type = "ipv4" }
  }

  variables {
    ip_address_rules = { IPV6 = { priority = 10, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/ipv6/0123456789abcdef" } }
  }

  expect_failures = [aws_lb_listener_rule.this]
}
