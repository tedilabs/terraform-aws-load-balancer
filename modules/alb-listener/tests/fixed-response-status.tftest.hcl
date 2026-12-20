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

run "fixed_response_299" {
  command = plan

  variables {
    default_action_parameters = { status_code = 299 }
    rules = [{
      priority          = 10
      conditions        = [{ type = "PATH", values = ["/status"] }]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 299 }
    }]
  }
}

run "fixed_response_301" {
  command = plan

  variables {
    default_action_parameters = { status_code = 301 }
    rules = [{
      priority          = 10
      conditions        = [{ type = "PATH", values = ["/status"] }]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 301 }
    }]
  }

  expect_failures = [var.default_action_parameters, var.rules]
}

run "fixed_response_400" {
  command = plan

  variables {
    default_action_parameters = { status_code = 400 }
    rules = [{
      priority          = 10
      conditions        = [{ type = "PATH", values = ["/status"] }]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 400 }
    }]
  }
}
