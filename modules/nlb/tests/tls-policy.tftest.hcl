mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { zone_ids = ["use1-az1"] }
  }
  mock_data "aws_subnet" {
    defaults = { vpc_id = "vpc-0123456789abcdef0", availability_zone_id = "use1-az1" }
  }
}

variables {
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
}

run "standalone_listener" {
  command = plan

  module {
    source = "../nlb-listener"
  }

  variables {
    load_balancer             = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/net/example/0123456789abcdef"
    port                      = 443
    protocol                  = "TLS"
    tls                       = { certificate = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012" }
    default_action_type       = "FORWARD"
    default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }
  }
}

run "inherited_and_explicit_policies" {
  command = plan

  variables {
    name            = "example"
    network_mapping = { use1-az1 = { subnet = "subnet-0123456789abcdef0" } }
    listeners = [
      {
        port                = 443
        protocol            = "TLS"
        default_action_type = "FORWARD"
        default_action_parameters = {
          target_group = run.standalone_listener.default_action.forward.target_group.arn
        }
        tls = { certificate = run.standalone_listener.tls.certificate }
      },
      {
        port                = 8443
        protocol            = "TLS"
        default_action_type = "FORWARD"
        default_action_parameters = {
          target_group = run.standalone_listener.default_action.forward.target_group.arn
        }
        tls = {
          certificate     = run.standalone_listener.tls.certificate
          security_policy = "ELBSecurityPolicy-TLS13-1-2-2021-06"
        }
      },
    ]
  }

  assert {
    condition     = module.listener["443"].tls.security_policy == run.standalone_listener.tls.security_policy
    error_message = "Omitting security_policy must use the standalone listener default."
  }

  assert {
    condition     = module.listener["8443"].tls.security_policy == "ELBSecurityPolicy-TLS13-1-2-2021-06"
    error_message = "An explicit TLS policy must take precedence."
  }
}
