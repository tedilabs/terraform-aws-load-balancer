mock_provider "aws" {}

variables {
  name           = "example"
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
  vpc_id         = "vpc-0123456789abcdef0"
  port           = 443
}

run "no_stickiness_block" {
  command = plan

  assert {
    condition = (
      length(aws_lb_target_group.this.stickiness) == 0 &&
      output.attributes.load_balancing.stickiness.enabled == false
    )
    error_message = "An ALB target with no stickiness block must report stickiness as disabled."
  }
}
