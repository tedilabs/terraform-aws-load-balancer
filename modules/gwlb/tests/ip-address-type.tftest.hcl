mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { zone_ids = ["use1-az1"] }
  }
  mock_data "aws_subnet" {
    defaults = {
      availability_zone_id = "use1-az1"
      cidr_block           = "10.0.0.0/24"
      ipv6_cidr_block      = "2001:db8:1::/64"
    }
  }
}

variables {
  name            = "example"
  region          = "us-east-1"
  telemetry       = { enabled = false }
  resource_group  = { enabled = false }
  network_mapping = { use1-az1 = { subnet = "subnet-0123456789abcdef0" } }
}

run "ipv4_by_default" {
  command = plan

  assert {
    condition     = aws_lb.this.ip_address_type == "ipv4" && output.ip_address_type == "IPV4"
    error_message = "The Gateway Load Balancer must default to IPv4."
  }
}

run "dualstack" {
  command = plan

  variables {
    ip_address_type = "DUALSTACK"
  }

  assert {
    condition     = aws_lb.this.ip_address_type == "dualstack" && output.ip_address_type == "DUALSTACK"
    error_message = "The Gateway Load Balancer must accept both IPv4 and IPv6 traffic."
  }
}

run "reject_ipv6_only" {
  command = plan

  variables {
    ip_address_type = "IPV6"
  }

  expect_failures = [var.ip_address_type]
}
