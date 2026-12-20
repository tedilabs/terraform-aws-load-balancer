mock_provider "aws" {}

variables {
  region              = "us-east-1"
  telemetry           = { enabled = false }
  resource_group      = { enabled = false }
  load_balancer       = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/example/0123456789abcdef"
  port                = 80
  protocol            = "HTTP"
  default_action_type = "FIXED_RESPONSE"
}

run "three_per_condition_five_in_total" {
  command = plan

  variables {
    rules = [{
      priority = 10
      conditions = [
        { type = "PATH", values = ["/a", "/b", "/c"] },
        { type = "HTTP_METHOD", values = ["GET", "HEAD"] },
      ]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 403 }
    }]
  }
}

run "reject_four_in_one_condition" {
  command = plan

  variables {
    rules = [{
      priority = 10
      conditions = [
        { type = "PATH", values = ["/a", "/b", "/c", "/d"] },
        { type = "HTTP_METHOD", values = ["GET"] },
      ]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 403 }
    }]
  }

  expect_failures = [var.rules]
}

run "reject_six_across_conditions" {
  command = plan

  variables {
    rules = [{
      priority = 10
      conditions = [
        { type = "PATH", values = ["/a", "/b", "/c"] },
        { type = "HTTP_METHOD", values = ["GET", "HEAD", "POST"] },
      ]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 403 }
    }]
  }

  expect_failures = [var.rules]
}
