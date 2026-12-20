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

run "register_two_ports" {
  command = plan

  variables {
    targets = [
      { instance = "i-0123456789abcdef0" },
      { key = "alternate", instance = "i-0123456789abcdef0", port = 8443 },
    ]
  }

  assert {
    condition = (
      length(aws_lb_target_group_attachment.this) == 2 &&
      aws_lb_target_group_attachment.this["i-0123456789abcdef0"].target_id == "i-0123456789abcdef0" &&
      coalesce(aws_lb_target_group_attachment.this["i-0123456789abcdef0"].port, var.port) == 443 &&
      aws_lb_target_group_attachment.this["alternate"].target_id == "i-0123456789abcdef0" &&
      aws_lb_target_group_attachment.this["alternate"].port == 8443
    )
    error_message = "The original target address and the additional registration must coexist."
  }
}

run "reject_same_effective_port" {
  command = plan

  variables {
    targets = [
      { instance = "i-0123456789abcdef0" },
      { key = "alternate", instance = "i-0123456789abcdef0", port = 443 },
    ]
  }

  expect_failures = [var.targets]
}
