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

run "preserve_attachment_keys" {
  command = plan

  variables {
    targets = [
      { ip_address = "10.0.0.12" },
      { key = "green", ip_address = "10.0.0.13" },
    ]
  }

  assert {
    condition = (
      aws_lb_target_group_attachment.this["10.0.0.12"].target_id == "10.0.0.12" &&
      aws_lb_target_group_attachment.this["green"].target_id == "10.0.0.13"
    )
    error_message = "Keys must preserve legacy addresses and never replace the AWS target ID."
  }
}

run "new_targets" {
  command = plan

  providers = {
    aws = aws
  }

  module {
    source = "./tests/fixtures/new-targets"
  }

  assert {
    condition     = length(module.group.targets) == 2
    error_message = "Both attachments must be planned before the target IDs are known."
  }
}
