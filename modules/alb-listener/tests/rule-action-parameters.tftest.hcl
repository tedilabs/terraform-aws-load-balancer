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

run "fixed_response_defaults" {
  command = plan

  variables {
    rules = [{
      priority    = 10
      conditions  = [{ type = "PATH", values = ["/api/*"] }]
      action_type = "FIXED_RESPONSE"
    }]
  }

  assert {
    condition = (
      output.rules["10"].action.fixed_response.status_code == "503" &&
      output.rules["10"].action.fixed_response.content_type == "text/plain"
    )
    error_message = "Omitting action parameters must produce a plain-text 503 response."
  }
}

run "forward_requires_target" {
  command = plan

  variables {
    rules = [{
      priority    = 10
      conditions  = [{ type = "PATH", values = ["/api/*"] }]
      action_type = "FORWARD"
    }]
  }

  expect_failures = [var.rules]
}

run "weighted_forward_requires_targets" {
  command = plan

  variables {
    rules = [{
      priority    = 10
      conditions  = [{ type = "PATH", values = ["/api/*"] }]
      action_type = "WEIGHTED_FORWARD"
    }]
  }

  expect_failures = [var.rules]
}
