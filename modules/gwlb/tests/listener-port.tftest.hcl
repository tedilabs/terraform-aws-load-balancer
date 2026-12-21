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
  network_mapping = {
    use1-az1 = { subnet = "subnet-0123456789abcdef0" }
  }
}

run "geneve_port" {
  command = plan

  variables {
    listeners = [{ port = 6081, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }

  assert {
    condition     = output.listeners["6081"].name == "example/GENEVE:6081" && output.listeners["6081"].port == 6081
    error_message = "The listener output must retain the GENEVE encapsulation port."
  }
}

run "reject_https_port" {
  command = plan

  variables {
    listeners = [{ port = 443, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }]
  }

  expect_failures = [var.listeners]
}
