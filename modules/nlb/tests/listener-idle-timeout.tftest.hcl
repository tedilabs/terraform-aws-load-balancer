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

variables {
  name            = "example"
  region          = "us-east-1"
  telemetry       = { enabled = false }
  resource_group  = { enabled = false }
  network_mapping = { use1-az1 = { subnet = "subnet-0123456789abcdef0" } }
}

run "default_idle_timeout" {
  command = plan

  variables {
    listeners = [{
      port                      = 80
      protocol                  = "TCP"
      default_action_type       = "FORWARD"
      default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
    }]
  }

  assert {
    condition     = output.listeners["80"].tcp_idle_timeout == 350
    error_message = "Expected the default TCP idle timeout."
  }
}

run "custom_idle_timeout" {
  command = plan

  variables {
    listeners = [{
      port                      = 80
      protocol                  = "TCP"
      tcp_idle_timeout          = 420
      default_action_type       = "FORWARD"
      default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
    }]
  }

  assert {
    condition     = output.listeners["80"].tcp_idle_timeout == 420
    error_message = "Expected the configured TCP idle timeout."
  }
}

run "udp_timeout" {
  command = plan

  variables {
    listeners = [{
      port                      = 53
      protocol                  = "UDP"
      tcp_idle_timeout          = 420
      default_action_type       = "FORWARD"
      default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }
    }]
  }

  expect_failures = [var.listeners]
}
