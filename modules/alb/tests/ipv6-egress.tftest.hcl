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

override_data {
  target = data.aws_subnet.this["use1-az2"]
  values = {
    vpc_id               = "vpc-0123456789abcdef0"
    availability_zone_id = "use1-az2"
  }
}

variables {
  name           = "example"
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
  vpc_id         = "vpc-0123456789abcdef0"
  network_mapping = {
    use1-az1 = { subnet = "subnet-0123456789abcdef0" }
    use1-az2 = { subnet = "subnet-0123456789abcdef1" }
  }
  ip_address_type = "DUALSTACK"
}

run "default_is_ipv4_only" {
  command = plan

  assert {
    condition     = keys(module.security_group[0].egress_rules) == ["default/ipv4/0"] && var.default_security_group.egress_rules[0].ipv4_cidrs[0] == "0.0.0.0/0"
    error_message = "Dual-stack mode must not grant IPv6 egress by default."
  }
}

run "restricted_ipv6_targets" {
  command = plan

  variables {
    default_security_group = {
      egress_rules = [{
        id         = "targets"
        protocol   = "tcp"
        from_port  = 443
        to_port    = 443
        ipv6_cidrs = ["2001:db8:1::/64"]
      }]
    }
  }

  assert {
    condition = (
      keys(module.security_group[0].egress_rules) == ["targets/ipv6/0"] &&
      module.security_group[0].egress_rules["targets/ipv6/0"].from_port == 443 &&
      module.security_group[0].egress_rules["targets/ipv6/0"].to_port == 443
    )
    error_message = "The example must allow only the configured IPv6 destination and port."
  }
}
