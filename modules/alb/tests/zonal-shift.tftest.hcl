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
    condition     = !aws_lb.this.enable_zonal_shift
    error_message = "Zonal shift must be opt-in."
  }
}

run "enabled" {
  command = plan

  variables {
    zonal_shift_enabled = true
  }

  assert {
    condition     = aws_lb.this.enable_zonal_shift && output.attributes.zonal_shift_enabled
    error_message = "Zonal shift should be enabled and exposed in the output."
  }
}
