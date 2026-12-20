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
}

run "ipv4_appliances" {
  command = plan

  variables {
    targets = [{ ip_address = "10.0.0.10" }, { ip_address = "192.168.0.10" }]
  }

  assert {
    condition = (
      aws_lb_target_group_attachment.this["10.0.0.10"].availability_zone == null &&
      aws_lb_target_group_attachment.this["192.168.0.10"].availability_zone == "all"
    )
    error_message = "Only appliances outside the VPC should use availability zone 'all'."
  }
}

run "reject_ipv6_appliance_in_dualstack_vpc" {
  command = plan

  variables {
    targets = [{ ip_address = "10.0.0.10" }, { ip_address = "2001:db8::10" }]
  }

  expect_failures = [var.targets]
}
