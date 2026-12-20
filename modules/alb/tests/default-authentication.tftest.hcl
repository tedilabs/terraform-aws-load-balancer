mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { zone_ids = ["use1-az1", "use1-az2"] }
  }
  mock_data "aws_subnet" {
    defaults = {
      vpc_id               = "vpc-0123456789abcdef0"
      availability_zone_id = "use1-az1"
      availability_zone    = "us-east-1a"
    }
  }
}

override_data {
  target = data.aws_subnet.this["use1-az2"]
  values = {
    vpc_id               = "vpc-0123456789abcdef0"
    availability_zone_id = "use1-az2"
    availability_zone    = "us-east-1b"
  }
}

variables {
  name            = "example"
  region          = "us-east-1"
  telemetry       = { enabled = false }
  resource_group  = { enabled = false }
  vpc_id          = "vpc-0123456789abcdef0"
  network_mapping = { use1-az1 = { subnet = "subnet-0123456789abcdef0" }, use1-az2 = { subnet = "subnet-0123456789abcdef1" } }
}

run "oidc_listener" {
  command = plan

  variables {
    oidc_client_secrets = { login = "mock-secret" }
    listeners = [{
      port     = 443
      protocol = "HTTPS"
      tls      = { certificate = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012" }
      default_authentication = { authenticate_oidc = {
        client_id              = "test-client"
        client_secret_key      = "login"
        issuer                 = "https://id.example.com"
        authorization_endpoint = "https://id.example.com/authorize"
        token_endpoint         = "https://id.example.com/token"
        user_info_endpoint     = "https://id.example.com/userinfo"
      } }
      default_action_type       = "FORWARD"
      default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
    }]
  }

  assert {
    condition     = output.listeners["443"].default_action.authentication_type == "AUTHENTICATE_OIDC" && !strcontains(jsonencode(output.listeners["443"].default_action), "mock-secret")
    error_message = "Expected the authentication type without the client secret."
  }
}
