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
  name                   = "example"
  region                 = "us-east-1"
  telemetry              = { enabled = false }
  resource_group         = { enabled = false }
  default_security_group = { enabled = false }
  network_mapping = {
    use1-az1 = { subnet = "subnet-0123456789abcdef0" }
  }
}

run "omit_secondary_ips" {
  command = plan

  assert {
    condition     = var.secondary_ips_auto_assigned_per_subnet == null
    error_message = "Do not force an existing count to zero when the input is omitted."
  }
}

run "accept_zero" {
  command = plan

  variables {
    secondary_ips_auto_assigned_per_subnet = 0
  }

  assert {
    condition     = aws_lb.this.secondary_ips_auto_assigned_per_subnet == 0 && output.attributes.secondary_ips_auto_assigned_per_subnet == 0
    error_message = "The NLB and attributes output must expose the configured count."
  }
}

run "accept_maximum" {
  command = plan

  variables {
    secondary_ips_auto_assigned_per_subnet = 7
  }

  assert {
    condition     = aws_lb.this.secondary_ips_auto_assigned_per_subnet == 7 && output.attributes.secondary_ips_auto_assigned_per_subnet == 7
    error_message = "The NLB and attributes output must expose the configured count."
  }
}

run "reject_negative" {
  command = plan

  variables {
    secondary_ips_auto_assigned_per_subnet = -1
  }

  expect_failures = [var.secondary_ips_auto_assigned_per_subnet]
}

run "reject_too_many" {
  command = plan

  variables {
    secondary_ips_auto_assigned_per_subnet = 8
  }

  expect_failures = [var.secondary_ips_auto_assigned_per_subnet]
}

run "reject_fractional" {
  command = plan

  variables {
    secondary_ips_auto_assigned_per_subnet = 1.5
  }

  expect_failures = [var.secondary_ips_auto_assigned_per_subnet]
}
