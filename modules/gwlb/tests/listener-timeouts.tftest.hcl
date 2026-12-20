mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { zone_ids = ["use1-az1"] }
  }
  mock_data "aws_subnet" {
    defaults = {
      cidr_block      = "10.0.0.0/24"
      ipv6_cidr_block = "2001:db8:1::/64"
    }
  }
}

variables {
  name            = "example"
  region          = "us-east-1"
  telemetry       = { enabled = false }
  resource_group  = { enabled = false }
  network_mapping = { use1-az1 = { subnet = "subnet-0123456789abcdef0" } }
  listeners       = [{ port = 6081, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
}

run "provider_defaults" {
  command = plan

  assert {
    condition     = aws_lb_listener.this[0].timeouts == null
    error_message = "Omitting listener timeouts must leave provider defaults intact."
  }
}

run "custom_timeouts" {
  command = plan

  variables {
    listener_timeouts = { create = "8m", update = "9m" }
  }

  assert {
    condition     = aws_lb_listener.this[0].timeouts.create == "8m" && aws_lb_listener.this[0].timeouts.update == "9m"
    error_message = "Listener timeouts must preserve independent operation settings."
  }
}

run "partial_timeout" {
  command = plan

  variables {
    listener_timeouts = { update = "7m" }
  }

  assert {
    condition     = aws_lb_listener.this[0].timeouts.create == null && aws_lb_listener.this[0].timeouts.update == "7m"
    error_message = "An omitted create timeout must still use the provider default."
  }
}
