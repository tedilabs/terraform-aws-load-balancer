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
  name           = "example"
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
  vpc_id         = "vpc-0123456789abcdef0"
  network_mapping = {
    use1-az1 = { subnet = "subnet-0123456789abcdef0" }
    use1-az2 = { subnet = "subnet-0123456789abcdef1" }
  }
}

run "matching_vpc" {
  command = plan
}

run "wrong_vpc_with_default_group" {
  command = plan

  variables {
    vpc_id = "vpc-0123456789abcdef1"
  }

  expect_failures = [var.vpc_id]
}

run "mixed_vpcs_without_default_group" {
  command = plan

  variables {
    default_security_group = { enabled = false }
  }

  override_data {
    target = data.aws_subnet.this["use1-az1"]
    values = { availability_zone_id = "use1-az1", vpc_id = "vpc-0123456789abcdef1" }
  }

  expect_failures = [var.vpc_id]
}
