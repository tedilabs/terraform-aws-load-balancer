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

override_data {
  target = data.aws_subnet.this["use1-az2"]
  values = {
    vpc_id               = "vpc-0123456789abcdef0"
    availability_zone_id = "use1-az2"
    ipv6_cidr_block      = "2001:db8:2::/64"
  }
}

variables {
  name                   = "example"
  region                 = "us-east-1"
  telemetry              = { enabled = false }
  resource_group         = { enabled = false }
  vpc_id                 = "vpc-0123456789abcdef0"
  default_security_group = { enabled = false }
  network_mapping = {
    use1-az1 = { subnet = "subnet-0123456789abcdef0" }
    use1-az2 = { subnet = "subnet-0123456789abcdef1" }
  }
}

run "default_ipv4" {
  command = plan

  assert {
    condition     = aws_lb.this.ip_address_type == "ipv4" && output.ip_address_type == "IPV4"
    error_message = "The default must remain IPv4."
  }
}

run "dualstack_without_public_ipv4" {
  command = plan

  variables {
    ip_address_type = "DUALSTACK_WITHOUT_PUBLIC_IPV4"
    is_public       = true
  }

  assert {
    condition     = aws_lb.this.ip_address_type == "dualstack-without-public-ipv4" && output.ip_address_type == "DUALSTACK_WITHOUT_PUBLIC_IPV4"
    error_message = "The AWS and module IP address types must use their respective spellings."
  }
}

run "reject_internal" {
  command = plan

  variables {
    ip_address_type = "DUALSTACK_WITHOUT_PUBLIC_IPV4"
  }

  expect_failures = [var.ip_address_type]
}

run "reject_ipv4_only_subnet" {
  command = plan

  variables {
    ip_address_type = "DUALSTACK_WITHOUT_PUBLIC_IPV4"
    is_public       = true
  }

  override_data {
    target = data.aws_subnet.this["use1-az1"]
    values = { vpc_id = "vpc-0123456789abcdef0", availability_zone_id = "use1-az1", ipv6_cidr_block = "" }
  }

  expect_failures = [var.ip_address_type]
}
