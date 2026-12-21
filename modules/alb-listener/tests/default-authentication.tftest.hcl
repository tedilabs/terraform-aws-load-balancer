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

run "no_authentication" {
  command = plan

  variables {
    default_action_type       = "FORWARD"
    default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
  }

  assert {
    condition     = length(aws_lb_listener.this.default_action) == 1 && output.default_action.authentication_type == null
    error_message = "Expected a single routing action."
  }
}

run "authenticate_cognito" {
  command = plan

  variables {
    default_action_type       = "FORWARD"
    default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
    default_authentication = { authenticate_cognito = {
      user_pool_arn       = "arn:aws:cognito-idp:us-east-1:123456789012:userpool/us-east-1_Example"
      user_pool_client_id = "testclient"
      user_pool_domain    = "login"
      session_timeout     = 3600
    } }
  }

  assert {
    condition     = aws_lb_listener.this.default_action[0].type == "authenticate-cognito" && aws_lb_listener.this.default_action[0].order == 1 && aws_lb_listener.this.default_action[1].type == "forward" && aws_lb_listener.this.default_action[1].order == 2 && output.default_action.authentication_type == "AUTHENTICATE_COGNITO" && !strcontains(jsonencode(output.default_action), "mock-secret")
    error_message = "Expected authentication before routing and no secret in the output."
  }
}

run "authenticate_oidc" {
  command = plan

  variables {
    default_action_type       = "FORWARD"
    default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
    default_authentication = { authenticate_oidc = {
      client_id              = "test-client"
      client_secret_key      = "login"
      issuer                 = "https://id.example.com"
      authorization_endpoint = "https://id.example.com/authorize"
      token_endpoint         = "https://id.example.com/token"
      user_info_endpoint     = "https://id.example.com/userinfo"
    } }
    oidc_client_secrets = { login = "mock-secret" }
  }

  assert {
    condition     = aws_lb_listener.this.default_action[0].type == "authenticate-oidc" && aws_lb_listener.this.default_action[0].order == 1 && aws_lb_listener.this.default_action[1].type == "forward" && aws_lb_listener.this.default_action[1].order == 2 && output.default_action.authentication_type == "AUTHENTICATE_OIDC" && !strcontains(jsonencode(output.default_action), "mock-secret")
    error_message = "Expected authentication before routing and no secret in the output."
  }
}

run "jwt_validation" {
  command = plan

  variables {
    default_action_type       = "FORWARD"
    default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
    default_authentication = { jwt_validation = {
      issuer            = "https://id.example.com"
      jwks_endpoint     = "https://id.example.com/.well-known/jwks.json"
      additional_claims = [{ name = "aud", format = "single-string", values = ["service"] }]
    } }
  }

  assert {
    condition     = aws_lb_listener.this.default_action[0].type == "jwt-validation" && aws_lb_listener.this.default_action[0].order == 1 && aws_lb_listener.this.default_action[1].type == "forward" && aws_lb_listener.this.default_action[1].order == 2 && output.default_action.authentication_type == "JWT_VALIDATION" && !strcontains(jsonencode(output.default_action), "mock-secret")
    error_message = "Expected authentication before routing and no secret in the output."
  }
}

run "http_rejected" {
  command = plan

  variables {
    protocol = "HTTP"
    tls      = {}
    default_authentication = { jwt_validation = {
      issuer            = "https://id.example.com"
      jwks_endpoint     = "https://id.example.com/.well-known/jwks.json"
      additional_claims = [{ name = "aud", format = "single-string", values = ["service"] }]
    } }
  }

  expect_failures = [var.default_authentication]
}

run "multiple_actions_rejected" {
  command = plan

  variables {
    default_authentication = {
      jwt_validation = {
        issuer            = "https://id.example.com"
        jwks_endpoint     = "https://id.example.com/.well-known/jwks.json"
        additional_claims = [{ name = "aud", format = "single-string", values = ["service"] }]
      }
      authenticate_cognito = {
        user_pool_arn       = "arn:aws:cognito-idp:us-east-1:123456789012:userpool/us-east-1_Example"
        user_pool_client_id = "testclient"
        user_pool_domain    = "login"
        session_timeout     = 3600
      }
    }
  }

  expect_failures = [var.default_authentication]
}
