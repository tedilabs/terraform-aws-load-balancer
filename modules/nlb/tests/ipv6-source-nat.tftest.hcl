mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { zone_ids = ["use1-az1", "use1-az2"] }
  }
  mock_data "aws_subnet" {
    defaults = {
      vpc_id               = "vpc-0123456789abcdef0"
      availability_zone_id = "use1-az1"
      ipv6_cidr_block      = "2001:db8:1::/64"
    }
  }
}

variables {
  name                   = "example"
  region                 = "us-east-1"
  telemetry              = { enabled = false }
  resource_group         = { enabled = false }
  default_security_group = { enabled = false }
  network_mapping = {
    use1-az1 = { subnet = "subnet-0123456789abcdef0" }
  }
}

run "ipv4_unchanged" {
  command = plan

  variables {
    listeners = [{ port = 53, protocol = "UDP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }

  assert {
    condition     = var.ipv6_source_nat_prefix_enabled == null
    error_message = "IPv4 must leave source NAT prefixes unset."
  }
}

run "dualstack_udp" {
  command = plan

  variables {
    ip_address_type                = "DUALSTACK"
    ipv6_source_nat_prefix_enabled = true
    listeners                      = [{ port = 53, protocol = "UDP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef", target_group_ip_address_type = "IPV6" }]
  }

  assert {
    condition     = aws_lb.this.enable_prefix_for_ipv6_source_nat == "on" && output.ipv6_source_nat_prefix_enabled
    error_message = "The NLB must enable source NAT prefixes."
  }
}

run "dualstack_tcp_udp" {
  command = plan

  variables {
    ip_address_type                = "DUALSTACK"
    ipv6_source_nat_prefix_enabled = true
    listeners                      = [{ port = 53, protocol = "TCP_UDP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef", target_group_ip_address_type = "IPV6" }]
  }

  assert {
    condition     = aws_lb.this.enable_prefix_for_ipv6_source_nat == "on" && output.ipv6_source_nat_prefix_enabled
    error_message = "The NLB must enable source NAT prefixes."
  }
}

run "remove_listeners" {
  command = plan

  variables {
    ip_address_type                = "DUALSTACK"
    ipv6_source_nat_prefix_enabled = true
  }

  assert {
    condition     = aws_lb.this.enable_prefix_for_ipv6_source_nat == "on" && length(module.listener) == 0
    error_message = "Listeners can be removed while prefixes remain enabled."
  }
}

run "disable_prefixes" {
  command = plan

  variables {
    ip_address_type                = "DUALSTACK"
    ipv6_source_nat_prefix_enabled = false
  }

  assert {
    condition     = aws_lb.this.enable_prefix_for_ipv6_source_nat == "off" && !output.ipv6_source_nat_prefix_enabled
    error_message = "Explicitly disabling source NAT must send off."
  }
}

run "reject_ipv4" {
  command = plan

  variables {
    ipv6_source_nat_prefix_enabled = true
  }

  expect_failures = [var.ipv6_source_nat_prefix_enabled]
}

run "reject_omitted_prefixes" {
  command = plan

  variables {
    ip_address_type = "DUALSTACK"
    listeners       = [{ port = 53, protocol = "UDP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef", target_group_ip_address_type = "IPV6" }]
  }

  expect_failures = [var.listeners]
}

run "reject_disable_with_listener" {
  command = plan

  variables {
    ip_address_type                = "DUALSTACK"
    ipv6_source_nat_prefix_enabled = false
    listeners                      = [{ port = 53, protocol = "TCP_UDP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef", target_group_ip_address_type = "IPV6" }]
  }

  expect_failures = [var.listeners]
}

run "reject_ipv4_target_group" {
  command = plan

  variables {
    ip_address_type                = "DUALSTACK"
    ipv6_source_nat_prefix_enabled = true
    listeners                      = [{ port = 53, protocol = "UDP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef", target_group_ip_address_type = "IPV4" }]
  }

  expect_failures = [var.listeners]
}

run "reject_missing_address_type" {
  command = plan

  variables {
    ip_address_type                = "DUALSTACK"
    ipv6_source_nat_prefix_enabled = true
    listeners                      = [{ port = 53, protocol = "UDP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }

  expect_failures = [var.listeners]
}
