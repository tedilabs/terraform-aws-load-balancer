mock_provider "aws" {
  mock_data "aws_vpc" {
    defaults = {
      cidr_block_associations = [{ cidr_block = "10.0.0.0/16" }]
      ipv6_cidr_block         = "2001:db8::/56"
    }
  }
}

variables {
  name           = "example"
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
  vpc_id         = "vpc-0123456789abcdef0"
  port           = 443
  protocol       = "HTTPS"
}

run "dns_disabled" {
  command = plan

  variables {
    dns_failover_condition            = { min_healthy_targets = { count = 0, percentage = 0 } }
    unhealthy_state_routing_condition = { min_healthy_targets = { count = 1, percentage = 0 } }
  }

  assert {
    condition = (
      output.dns_failover_condition.min_healthy_targets.count == 0 &&
      output.dns_failover_condition.min_healthy_targets.percentage == 0
    )
    error_message = "The DNS failover thresholds must round-trip through the target group."
  }
}

run "equal_thresholds" {
  command = plan

  variables {
    dns_failover_condition            = { min_healthy_targets = { count = 2, percentage = 60 } }
    unhealthy_state_routing_condition = { min_healthy_targets = { count = 2, percentage = 60 } }
  }

  assert {
    condition = (
      output.dns_failover_condition.min_healthy_targets.count == 2 &&
      output.dns_failover_condition.min_healthy_targets.percentage == 60
    )
    error_message = "The DNS failover thresholds must round-trip through the target group."
  }
}

run "dns_percentage_only" {
  command = plan

  variables {
    dns_failover_condition            = { min_healthy_targets = { count = 0, percentage = 70 } }
    unhealthy_state_routing_condition = { min_healthy_targets = { count = 1, percentage = 30 } }
  }

  assert {
    condition = (
      output.dns_failover_condition.min_healthy_targets.count == 0 &&
      output.dns_failover_condition.min_healthy_targets.percentage == 70
    )
    error_message = "The DNS failover thresholds must round-trip through the target group."
  }
}

run "count_too_low" {
  command = plan

  variables {
    dns_failover_condition            = { min_healthy_targets = { count = 1, percentage = 0 } }
    unhealthy_state_routing_condition = { min_healthy_targets = { count = 2, percentage = 0 } }
  }

  expect_failures = [var.unhealthy_state_routing_condition]
}

run "percentage_too_low" {
  command = plan

  variables {
    dns_failover_condition            = { min_healthy_targets = { count = 0, percentage = 30 } }
    unhealthy_state_routing_condition = { min_healthy_targets = { count = 1, percentage = 50 } }
  }

  expect_failures = [var.unhealthy_state_routing_condition]
}
