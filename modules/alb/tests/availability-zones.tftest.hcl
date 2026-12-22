mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { zone_ids = ["use1-az1", "use1-az2"] }
  }
  mock_data "aws_subnet" {
    defaults = {
      vpc_id               = "vpc-0123456789abcdef0"
      availability_zone_id = "use1-az1"
    }
  }
}

override_data {
  target = data.aws_subnet.this["use1-az2"]
  values = {
    vpc_id               = "vpc-0123456789abcdef0"
    availability_zone_id = "use1-az2"
  }
}

variables {
  name                   = "example"
  region                 = "us-east-1"
  telemetry              = { enabled = false }
  resource_group         = { enabled = false }
  vpc_id                 = "vpc-0123456789abcdef0"
  default_security_group = { enabled = false }
  network_mapping = {
    use1-az1 = { subnet = "subnet-0123456789abcdef0" }
    use1-az2 = { subnet = "subnet-0123456789abcdef1" }
  }
}

run "matching_zones" {
  command = plan

  assert {
    condition     = toset(output.availability_zone_ids) == toset(["use1-az1", "use1-az2"])
    error_message = "Both requested zones must be enabled."
  }
}

run "unavailable_zone" {
  command = plan

  variables {
    network_mapping = {
      use1-az1 = { subnet = "subnet-0123456789abcdef0" }
      use1-az2 = { subnet = "subnet-0123456789abcdef1" }
      use1-az3 = { subnet = "subnet-0123456789abcdef2" }
    }
  }

  expect_failures = [data.aws_subnet.this["use1-az3"]]
}

run "mismatched_subnet" {
  command = plan

  override_data {
    target = data.aws_subnet.this["use1-az1"]
    values = { availability_zone_id = "use1-az2", vpc_id = "vpc-0123456789abcdef0" }
  }

  expect_failures = [data.aws_subnet.this["use1-az1"]]
}
