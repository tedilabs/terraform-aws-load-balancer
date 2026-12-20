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

run "one_transform_of_each_type" {
  command = plan

  variables {
    rules = [{
      priority          = 10
      conditions        = [{ type = "PATH", values = ["/old"] }]
      action_type       = "FORWARD"
      action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }
      transforms = [
        { type = "HOST_HEADER_REWRITE", rewrite = { regex = "^(.*)$", replace = "host0.example.com" } },
        { type = "URL_REWRITE", rewrite = { regex = "^(.*)$", replace = "/new-1" } },
      ]
    }]
  }

  assert {
    condition     = length(aws_lb_listener_rule.this["10"].transform) == 2
    error_message = "Both the host and URL rewrites must be forwarded."
  }
}

run "reject_repeated_url_rewrites" {
  command = plan

  variables {
    rules = [{
      priority          = 10
      conditions        = [{ type = "PATH", values = ["/old"] }]
      action_type       = "FORWARD"
      action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }
      transforms = [
        { type = "URL_REWRITE", rewrite = { regex = "^(.*)$", replace = "/new-0" } },
        { type = "URL_REWRITE", rewrite = { regex = "^(.*)$", replace = "/new-1" } },
      ]
    }]
  }

  expect_failures = [var.rules]
}

run "reject_repeated_host_rewrites" {
  command = plan

  variables {
    rules = [{
      priority          = 10
      conditions        = [{ type = "PATH", values = ["/old"] }]
      action_type       = "FORWARD"
      action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }
      transforms = [
        { type = "HOST_HEADER_REWRITE", rewrite = { regex = "^(.*)$", replace = "host0.example.com" } },
        { type = "HOST_HEADER_REWRITE", rewrite = { regex = "^(.*)$", replace = "host1.example.com" } },
      ]
    }]
  }

  expect_failures = [var.rules]
}
