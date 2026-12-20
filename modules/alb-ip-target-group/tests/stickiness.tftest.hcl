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

run "reject_sticky_algorithm" {
  command = plan

  variables {
    load_balancing = { algorithm = "WEIGHTED_RANDOM", stickiness = { enabled = true } }
  }

  expect_failures = [var.load_balancing]
}

run "reject_sticky_cross_zone_strategy" {
  command = plan

  variables {
    load_balancing = { cross_zone_strategy = "DISABLED", stickiness = { enabled = true } }
  }

  expect_failures = [var.load_balancing]
}

run "sticky_round_robin" {
  command = plan

  variables {
    load_balancing = { algorithm = "ROUND_ROBIN", stickiness = { enabled = true, type = "LB_COOKIE" } }
  }

  assert {
    condition     = aws_lb_target_group.this.stickiness[0].enabled
    error_message = "Round robin supports sticky sessions with load-balancer cookies."
  }
}
