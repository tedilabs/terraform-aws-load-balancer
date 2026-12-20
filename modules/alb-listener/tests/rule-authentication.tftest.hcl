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

run "protected_and_public_rules" {
  command = plan

  variables {
    oidc_client_secrets = { login = "mock-secret" }
    rules = [
      {
        priority   = 10
        conditions = [{ type = "PATH", values = ["/route-10"] }]
        authentication = { authenticate_cognito = {
          user_pool_arn       = "arn:aws:cognito-idp:us-east-1:123456789012:userpool/us-east-1_Example"
          user_pool_client_id = "testclient"
          user_pool_domain    = "login"
          session_timeout     = 3600
        } }
        action_type       = "FORWARD"
        action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
      },
      {
        priority   = 20
        conditions = [{ type = "PATH", values = ["/route-20"] }]
        authentication = { authenticate_oidc = {
          client_id              = "test-client"
          client_secret_key      = "login"
          issuer                 = "https://id.example.com"
          authorization_endpoint = "https://id.example.com/authorize"
          token_endpoint         = "https://id.example.com/token"
          user_info_endpoint     = "https://id.example.com/userinfo"
        } }
        action_type       = "FORWARD"
        action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
      },
      {
        priority   = 30
        conditions = [{ type = "PATH", values = ["/route-30"] }]
        authentication = { jwt_validation = {
          issuer            = "https://id.example.com"
          jwks_endpoint     = "https://id.example.com/.well-known/jwks.json"
          additional_claims = [{ name = "aud", format = "single-string", values = ["service"] }]
        } }
        action_type       = "FIXED_RESPONSE"
        action_parameters = { status_code = "200", data = "ok" }
      },
      {
        priority          = 40
        conditions        = [{ type = "PATH", values = ["/route-40"] }]
        action_type       = "FORWARD"
        action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
      }
    ]
  }

  assert {
    condition     = aws_lb_listener_rule.this["10"].action[0].type == "authenticate-cognito" && aws_lb_listener_rule.this["10"].action[0].order == 1 && aws_lb_listener_rule.this["10"].action[1].order == 2 && aws_lb_listener_rule.this["10"].action[1].type == "forward" && output.rules["20"].action.authentication_type == "AUTHENTICATE_OIDC" && output.rules["30"].action.fixed_response.status_code == "200" && length(aws_lb_listener_rule.this["40"].action) == 1 && output.rules["40"].action.authentication_type == null && !strcontains(jsonencode(output.rules), "mock-secret")
    error_message = "Expected ordered authentication and routing, a public rule, and no client secret in outputs."
  }
}

run "http_rejected" {
  command = plan

  variables {
    protocol = "HTTP"
    tls      = {}
    rules = [{
      priority   = 10
      conditions = [{ type = "PATH", values = ["/route-10"] }]
      authentication = { jwt_validation = {
        issuer            = "https://id.example.com"
        jwks_endpoint     = "https://id.example.com/.well-known/jwks.json"
        additional_claims = [{ name = "aud", format = "single-string", values = ["service"] }]
      } }
      action_type       = "FORWARD"
      action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
    }]
  }

  expect_failures = [var.rules]
}

run "unsupported_authentication_rejected" {
  command = plan

  variables {
    rules = [{
      priority          = 10
      conditions        = [{ type = "PATH", values = ["/route-10"] }]
      authentication    = { unknown = {} }
      action_type       = "FORWARD"
      action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
    }]
  }

  expect_failures = [var.rules]
}

run "multiple_actions_rejected" {
  command = plan

  variables {
    rules = [{
      priority   = 10
      conditions = [{ type = "PATH", values = ["/route-10"] }]
      authentication = { authenticate_cognito = {
        user_pool_arn       = "arn:aws:cognito-idp:us-east-1:123456789012:userpool/us-east-1_Example"
        user_pool_client_id = "testclient"
        user_pool_domain    = "login"
        session_timeout     = 3600
        }
        jwt_validation = {
          issuer            = "https://id.example.com"
          jwks_endpoint     = "https://id.example.com/.well-known/jwks.json"
          additional_claims = [{ name = "aud", format = "single-string", values = ["service"] }]
      } }
      action_type       = "FORWARD"
      action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
    }]
  }

  expect_failures = [var.rules]
}
