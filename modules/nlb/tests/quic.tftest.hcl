mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { zone_ids = ["use1-az1", "use1-az2"] }
  }
  mock_data "aws_subnet" {
    defaults = {
      vpc_id               = "vpc-0123456789abcdef0"
      availability_zone_id = "use1-az1"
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

run "quic_over_ipv4" {
  command = plan

  variables {
    listeners = [{ port = 443, protocol = "QUIC", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }
}

run "tcp_quic_over_ipv4" {
  command = plan

  variables {
    listeners = [{ port = 443, protocol = "TCP_QUIC", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }
}

run "reject_default_group" {
  command = plan

  variables {
    default_security_group = {}
    listeners              = [{ port = 443, protocol = "QUIC", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }

  expect_failures = [var.listeners]
}

run "reject_additional_group" {
  command = plan

  variables {
    security_groups = ["sg-0123456789abcdef0"]
    listeners       = [{ port = 443, protocol = "TCP_QUIC", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }

  expect_failures = [var.listeners]
}

run "reject_dualstack" {
  command = plan

  variables {
    ip_address_type = "DUALSTACK"
    listeners       = [{ port = 443, protocol = "QUIC", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }

  expect_failures = [var.listeners]
}

run "reject_udp" {
  command = plan

  variables {
    listeners = [{ port = 443, protocol = "QUIC", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }, { port = 444, protocol = "UDP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }

  expect_failures = [var.listeners]
}

run "reject_tcp_udp" {
  command = plan

  variables {
    listeners = [{ port = 443, protocol = "TCP_QUIC", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }, { port = 444, protocol = "TCP_UDP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }

  expect_failures = [var.listeners]
}

run "reject_multiple" {
  command = plan

  variables {
    listeners = [{ port = 443, protocol = "TCP_QUIC", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }, { port = 444, protocol = "QUIC", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }

  expect_failures = [var.listeners]
}
