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

variables {
  name           = "example"
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
  vpc_id         = "vpc-0123456789abcdef0"
  network_mapping = {
    use1-az1 = { subnet = "subnet-0123456789abcdef0" }
  }
}

run "reject_empty_mapping" {
  command = plan

  variables {
    network_mapping = {}
  }

  expect_failures = [var.network_mapping]
}

run "allow_single_subnet" {
  command = plan
}
