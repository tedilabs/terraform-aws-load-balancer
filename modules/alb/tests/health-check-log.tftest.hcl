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

run "disabled_by_default" {
  command = plan

  assert {
    condition     = length(aws_lb.this.health_check_logs) == 0
    error_message = "Logging must remain disabled by default."
  }
}

run "enabled" {
  command = plan

  variables {
    health_check_log = { enabled = true, s3_bucket = { name = "example-logs", key_prefix = "events" } }
  }

  assert {
    condition     = aws_lb.this.health_check_logs[0].enabled && aws_lb.this.health_check_logs[0].bucket == "example-logs" && aws_lb.this.health_check_logs[0].prefix == "events"
    error_message = "The log configuration must preserve its own bucket and prefix."
  }
}

run "independent_destinations" {
  command = plan

  variables {
    health_check_log = { enabled = true, s3_bucket = { name = "example-logs", key_prefix = "events" } }
    access_log       = { enabled = true, s3_bucket = { name = "access-logs" } }
    connection_log   = { enabled = true, s3_bucket = { name = "connection-logs" } }
  }

  assert {
    condition     = aws_lb.this.health_check_logs[0].prefix == "events" && aws_lb.this.access_logs[0].bucket == "access-logs" && aws_lb.this.connection_logs[0].bucket == "connection-logs"
    error_message = "Enabling different log types must preserve each destination."
  }
}

run "missing_bucket" {
  command = plan

  variables {
    health_check_log = { enabled = true }
  }

  expect_failures = [var.health_check_log]
}
