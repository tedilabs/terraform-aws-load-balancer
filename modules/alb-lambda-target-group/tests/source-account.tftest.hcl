mock_provider "aws" {
  mock_resource "aws_lb_target_group" {
    override_during = plan
    defaults        = { arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/6d0ecf831eec9f09" }
  }
}

variables {
  name           = "example"
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
}

run "restrict_invocations" {
  command = plan

  variables {
    targets = [{ lambda_function = "arn:aws:lambda:us-east-1:123456789012:function:handler" }]
  }

  assert {
    condition = (
      aws_lambda_permission.this[0].source_arn == "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/6d0ecf831eec9f09" &&
      aws_lambda_permission.this[0].source_account == "123456789012" &&
      aws_lambda_permission.this[0].principal == "elasticloadbalancing.amazonaws.com"
    )
    error_message = "The permission must match the target group ARN and its owning account."
  }
}

run "no_target" {
  command = plan

  assert {
    condition     = length(aws_lambda_permission.this) == 0
    error_message = "An empty target group must not grant permission."
  }
}
