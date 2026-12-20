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
    listeners = [{ port = 6081, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }]
  }

  assert {
    condition     = output.listeners["6081"].tcp_idle_timeout == 350
    error_message = "Expected a 350-second timeout."
  }
}

run "timeout_60" {
  command = plan

  variables {
    listeners = [{ port = 6081, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef", tcp_idle_timeout = 60 }]
  }

  assert {
    condition     = aws_lb_listener.this[0].tcp_idle_timeout_seconds == 60
    error_message = "Expected the configured timeout."
  }
}

run "timeout_6000" {
  command = plan

  variables {
    listeners = [{ port = 6081, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef", tcp_idle_timeout = 6000 }]
  }

  assert {
    condition     = aws_lb_listener.this[0].tcp_idle_timeout_seconds == 6000
    error_message = "Expected the configured timeout."
  }
}

run "timeout_59" {
  command = plan

  variables {
    listeners = [{ port = 6081, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef", tcp_idle_timeout = 59 }]
  }

  expect_failures = [var.listeners]
}

run "timeout_6001" {
  command = plan

  variables {
    listeners = [{ port = 6081, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef", tcp_idle_timeout = 6001 }]
  }

  expect_failures = [var.listeners]
}

run "timeout_60_5" {
  command = plan

  variables {
    listeners = [{ port = 6081, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef", tcp_idle_timeout = 60.5 }]
  }

  expect_failures = [var.listeners]
}
