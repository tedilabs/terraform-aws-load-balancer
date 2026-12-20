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

run "default_duration" {
  command = plan

  assert {
    condition     = aws_lb.this.client_keep_alive == 3600
    error_message = "Keep the existing one-hour connection lifetime."
  }
}

run "duration_60" {
  command = plan

  variables {
    client_keep_alive = 60
    idle_timeout      = 120
  }

  assert {
    condition     = output.attributes.client_keep_alive == 60 && aws_lb.this.idle_timeout == 120
    error_message = "The keepalive duration must be independent of idle timeout."
  }
}

run "duration_604800" {
  command = plan

  variables {
    client_keep_alive = 604800
    idle_timeout      = 120
  }

  assert {
    condition     = output.attributes.client_keep_alive == 604800 && aws_lb.this.idle_timeout == 120
    error_message = "The keepalive duration must be independent of idle timeout."
  }
}

run "duration_59" {
  command = plan

  variables {
    client_keep_alive = 59
    idle_timeout      = 120
  }

  expect_failures = [var.client_keep_alive]
}

run "duration_604801" {
  command = plan

  variables {
    client_keep_alive = 604801
    idle_timeout      = 120
  }

  expect_failures = [var.client_keep_alive]
}
