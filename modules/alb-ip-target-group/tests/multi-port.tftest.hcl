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

run "register_two_ports" {
  command = plan

  variables {
    targets = [
      { ip_address = "10.0.0.12" },
      { key = "alternate", ip_address = "10.0.0.12", port = 8443 },
    ]
  }

  assert {
    condition = (
      length(aws_lb_target_group_attachment.this) == 2 &&
      aws_lb_target_group_attachment.this["10.0.0.12"].target_id == "10.0.0.12" &&
      coalesce(aws_lb_target_group_attachment.this["10.0.0.12"].port, var.port) == 443 &&
      aws_lb_target_group_attachment.this["alternate"].target_id == "10.0.0.12" &&
      aws_lb_target_group_attachment.this["alternate"].port == 8443
    )
    error_message = "The original target address and the additional registration must coexist."
  }
}

run "reject_same_effective_port" {
  command = plan

  variables {
    targets = [
      { ip_address = "10.0.0.12" },
      { key = "alternate", ip_address = "10.0.0.12", port = 443 },
    ]
  }

  expect_failures = [var.targets]
}
