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

run "effective_ports" {
  command = plan

  variables {
    targets = [
      { instance = "i-0123456789abcdef0" },
      { instance = "i-0123456789abcdef1", port = 8443 },
    ]
  }

  assert {
    condition = (
      output.targets[0].port == 443 &&
      output.targets[1].port == 8443 &&
      aws_lb_target_group_attachment.this["i-0123456789abcdef0"].port == null
    )
    error_message = "Report effective ports without setting an attachment override for an omitted port."
  }
}
