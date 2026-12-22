mock_provider "aws" {}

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
      { instance = "i-0123456789abcdef0" },
      { key = "green", instance = "i-0123456789abcdef1" },
    ]
  }

  assert {
    condition = (
      aws_lb_target_group_attachment.this["i-0123456789abcdef0"].target_id == "i-0123456789abcdef0" &&
      aws_lb_target_group_attachment.this["green"].target_id == "i-0123456789abcdef1"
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
