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

run "patterns" {
  command = plan

  variables {
    rules = [{
      priority          = 10
      conditions        = [{ type = "PATH", values = ["/api/*"] }]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 403 }
    }]
  }

  assert {
    condition     = one(one(aws_lb_listener_rule.this["10"].condition).path_pattern[0].values) == "/api/*"
    error_message = "The listener rule must preserve the configured match expressions."
  }
}

run "regular_expressions" {
  command = plan

  variables {
    rules = [{
      priority = 10
      conditions = [
        { type = "HOST", regex_values = ["^api[.]example[.]com$"] },
        { type = "HTTP_HEADER", name = "X-Version", regex_values = ["^v[0-9]+$"] },
        { type = "PATH", regex_values = ["^/api/.*$"] },
      ]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 403 }
    }]
  }

  assert {
    condition = alltrue([
      for condition in aws_lb_listener_rule.this["10"].condition :
      try(one(condition.host_header[0].regex_values) == "^api[.]example[.]com$", false) ||
      try(one(condition.http_header[0].regex_values) == "^v[0-9]+$", false) ||
      try(one(condition.path_pattern[0].regex_values) == "^/api/.*$", false)
    ])
    error_message = "The listener rule must preserve the configured match expressions."
  }
}

run "reject_both" {
  command = plan

  variables {
    rules = [{
      priority          = 10
      conditions        = [{ type = "HOST", values = ["api.example.com"], regex_values = ["^api[.]example[.]com$"] }]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 403 }
    }]
  }

  expect_failures = [var.rules]
}

run "reject_neither" {
  command = plan

  variables {
    rules = [{
      priority          = 10
      conditions        = [{ type = "PATH" }]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 403 }
    }]
  }

  expect_failures = [var.rules]
}

run "reject_method_regex" {
  command = plan

  variables {
    rules = [{
      priority          = 10
      conditions        = [{ type = "HTTP_METHOD", regex_values = ["^GET$"] }]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 403 }
    }]
  }

  expect_failures = [var.rules]
}

run "reject_four_expressions" {
  command = plan

  variables {
    rules = [{
      priority          = 10
      conditions        = [{ type = "PATH", regex_values = ["^/a", "^/b", "^/c", "^/d"] }]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 403 }
    }]
  }

  expect_failures = [var.rules]
}

run "reject_six_matches" {
  command = plan

  variables {
    rules = [{
      priority = 10
      conditions = [
        { type = "HOST", values = ["a.example.com", "b.example.com", "c.example.com"] },
        { type = "PATH", regex_values = ["^/a", "^/b", "^/c"] },
      ]
      action_type       = "FIXED_RESPONSE"
      action_parameters = { status_code = 403 }
    }]
  }

  expect_failures = [var.rules]
}
