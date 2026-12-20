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

run "single_target" {
  command = plan

  variables {
    listeners = [{ port = 80, protocol = "TCP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }]
  }

  assert {
    condition     = output.listeners["80"].default_action.forward.target_group.arn == "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef"
    error_message = "Expected a single target group."
  }
}

run "weighted_targets" {
  command = plan

  variables {
    listeners = [{ port = 80, protocol = "TCP", targets = [{ target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef", weight = 90 }, { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/green/0123456789abcdef", weight = 10 }], stickiness_duration = 120 }]
  }

  assert {
    condition     = output.listeners["80"].default_action.weighted_forward.targets[0].weight == 90 && output.listeners["80"].default_action.weighted_forward.targets[1].weight == 10 && output.listeners["80"].default_action.weighted_forward.stickiness.duration == 120
    error_message = "Expected a weighted split with stickiness."
  }
}

run "conflicting_targets" {
  command = plan

  variables {
    listeners = [{ port = 80, protocol = "TCP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef", targets = [{ target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef", weight = 90 }, { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/green/0123456789abcdef", weight = 10 }] }]
  }

  expect_failures = [var.listeners]
}

run "unsupported_stickiness" {
  command = plan

  variables {
    listeners = [{ port = 80, protocol = "TCP", target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef", stickiness_duration = 120 }]
  }

  expect_failures = [var.listeners]
}

run "missing_targets" {
  command = plan

  variables {
    listeners = [{ port = 80, protocol = "TCP" }]
  }

  expect_failures = [var.listeners]
}
