mock_provider "aws" {
  mock_data "aws_lb" {
    defaults = { ip_address_type = "dualstack" }
  }
  mock_data "aws_availability_zones" {
    defaults = { zone_ids = ["use1-az1", "use1-az2"] }
  }
  mock_data "aws_subnet" {
    defaults = {
      vpc_id            = "vpc-0123456789abcdef0"
      availability_zone = "us-east-1a"
    }
  }
}

variables {
  name            = "example"
  region          = "us-east-1"
  telemetry       = { enabled = false }
  resource_group  = { enabled = false }
  network_mapping = { use1-az1 = { subnet = "subnet-0123456789abcdef0" }, use1-az2 = { subnet = "subnet-0123456789abcdef1" } }
}


run "dualstack_listener" {
  command = plan

  variables {
    ip_address_type = "DUALSTACK"
    listeners = [{
      port             = 443
      protocol         = "TCP"
      target_group     = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/default/0123456789abcdef"
      ip_address_rules = { IPV6 = { priority = 10, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/ipv6/0123456789abcdef" } }
    }]
  }

  assert {
    condition = (
      output.listeners["443"].ip_address_rules["IPV6"].target_group == "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/ipv6/0123456789abcdef" &&
      output.listeners["443"].default_action.forward.target_group.arn == "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/default/0123456789abcdef"
    )
    error_message = "The parent must pass the IPv6 rule and keep the default target group."
  }
}

run "reject_ipv4_only" {
  command = plan

  variables {
    listeners = [{
      port             = 443
      protocol         = "TCP"
      target_group     = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/default/0123456789abcdef"
      ip_address_rules = { IPV6 = { priority = 10, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/ipv6/0123456789abcdef" } }
    }]
  }

  expect_failures = [var.listeners]
}
