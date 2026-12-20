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

run "allow_origin" {
  command = plan

  variables {
    overwrite_response_headers = {
      cors = { allow_origin = "https://app.example.com" }
    }
  }

  assert {
    condition = (
      output.overwrite_response_headers.cors.allow_origin == var.overwrite_response_headers.cors.allow_origin &&
      output.overwrite_response_headers.cors.allow_origins == output.overwrite_response_headers.cors.allow_origin
    )
    error_message = "The singular key and the compatibility alias must return the configured origin."
  }
}

run "reuse_origin" {
  command = plan

  variables {
    overwrite_response_headers = {
      cors = { allow_origin = run.allow_origin.overwrite_response_headers.cors.allow_origin }
    }
  }

  assert {
    condition     = aws_lb_listener.this.routing_http_response_access_control_allow_origin_header_value == "https://app.example.com"
    error_message = "The CORS origin must survive a round trip through the module output."
  }
}
