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

run "unreserved" {
  command = plan

  assert {
    condition     = length(aws_lb.this.minimum_load_balancer_capacity) == 0
    error_message = "Capacity reservations must be opt-in."
  }
}

run "reserved" {
  command = plan

  variables {
    minimum_capacity_units = 100
  }

  assert {
    condition     = aws_lb.this.minimum_load_balancer_capacity[0].capacity_units == 100
    error_message = "The reservation must match the requested units."
  }
}

run "remove_reservation" {
  command = plan

  variables {
    minimum_capacity_units = null
  }

  assert {
    condition     = length(aws_lb.this.minimum_load_balancer_capacity) == 0
    error_message = "An explicit null must omit the reservation."
  }
}

run "reject_zero" {
  command = plan

  variables {
    minimum_capacity_units = 0
  }

  expect_failures = [var.minimum_capacity_units]
}
