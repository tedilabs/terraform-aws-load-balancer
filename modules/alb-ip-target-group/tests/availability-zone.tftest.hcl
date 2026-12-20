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

run "external_enabled" {
  command = plan

  variables {
    load_balancing = { cross_zone_strategy = "ENABLED" }
    targets        = [{ ip_address = "192.168.0.4" }]
  }

  assert {
    condition     = output.targets[0].availability_zone == "all" && output.targets[0].is_external
    error_message = "Cross-zone routing must use all zones for external IPs."
  }
}

run "external_disabled" {
  command = plan

  variables {
    load_balancing = { cross_zone_strategy = "DISABLED" }
    targets        = [{ key = "outside", ip_address = "192.168.0.4", availability_zone = "us-east-1a" }]
  }

  assert {
    condition     = output.targets[0].availability_zone == "us-east-1a" && output.targets[0].is_external
    error_message = "The named zone must not hide that the IP is external."
  }
}

run "internal_disabled" {
  command = plan

  variables {
    load_balancing = { cross_zone_strategy = "DISABLED" }
    targets        = [{ ip_address = "10.0.0.7" }]
  }

  assert {
    condition     = output.targets[0].availability_zone == null && !output.targets[0].is_external
    error_message = "AWS must infer the zone for an IP inside the VPC."
  }
}

run "reject_missing_zone" {
  command = plan

  variables {
    load_balancing = { cross_zone_strategy = "DISABLED" }
    targets        = [{ ip_address = "192.168.0.4" }]
  }

  expect_failures = [aws_lb_target_group_attachment.this]
}

run "reject_all_zones" {
  command = plan

  variables {
    load_balancing = { cross_zone_strategy = "DISABLED" }
    targets        = [{ ip_address = "192.168.0.4", availability_zone = "all" }]
  }

  expect_failures = [aws_lb_target_group_attachment.this]
}

run "reject_named_zone" {
  command = plan

  variables {
    load_balancing = { cross_zone_strategy = "ENABLED" }
    targets        = [{ ip_address = "192.168.0.4", availability_zone = "us-east-1a" }]
  }

  expect_failures = [aws_lb_target_group_attachment.this]
}
