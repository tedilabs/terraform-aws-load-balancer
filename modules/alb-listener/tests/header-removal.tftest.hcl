mock_provider "aws" {}

variables {
  region              = "us-east-1"
  telemetry           = { enabled = false }
  resource_group      = { enabled = false }
  load_balancer       = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/example/0123456789abcdef"
  port                = 443
  protocol            = "HTTPS"
  tls                 = { certificate = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012" }
  default_action_type = "FIXED_RESPONSE"
}

run "configured_headers" {
  command = plan

  variables {
    overwrite_response_headers = {
      cors = { allow_origin = "https://old.example.com" }
    }
    rename_tls_request_headers = { X-Amzn-Tls-Version = "X-Legacy-Version" }
  }

  assert {
    condition = (
      aws_lb_listener.this.routing_http_response_access_control_allow_origin_header_value == "https://old.example.com" &&
      aws_lb_listener.this.routing_http_request_x_amzn_tls_version_header_name == "X-Legacy-Version"
    )
    error_message = "Configured header attributes must reach the listener."
  }
}

run "omitted_headers_can_retain_remote_values" {
  command = plan

  # Simulate the computed values retained by AWS provider 6.75.0 after removing both settings.
  override_resource {
    target          = aws_lb_listener.this
    override_during = plan
    values = {
      routing_http_response_access_control_allow_origin_header_value = "https://old.example.com"
      routing_http_request_x_amzn_tls_version_header_name            = "X-Legacy-Version"
    }
  }

  assert {
    condition = (
      var.overwrite_response_headers.cors.allow_origin == null &&
      length(var.rename_tls_request_headers) == 0 &&
      output.overwrite_response_headers.cors.allow_origins == "https://old.example.com" &&
      aws_lb_listener.this.routing_http_request_x_amzn_tls_version_header_name == "X-Legacy-Version"
    )
    error_message = "An omitted setting must not mask a header value retained on the listener."
  }
}
