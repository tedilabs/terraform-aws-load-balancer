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

run "unchanged_default_name" {
  command = plan

  assert {
    condition     = module.security_group[0].name == var.name
    error_message = "Default names must remain stable."
  }
}

run "explicit_fixed_name" {
  command = plan

  variables {
    default_security_group = { name = "example-sg", description = "Updated" }
  }

  assert {
    condition     = module.security_group[0].name == "example-sg"
    error_message = "Explicit names must remain stable by default."
  }
}

run "initial" {
  command = plan

  variables {
    default_security_group = { name = "example-sg", description = "Original", description_hash_enabled = true }
  }

  assert {
    condition     = module.security_group[0].name == "example-sg-${substr(sha256("Original"), 0, 12)}"
    error_message = "The security group name must track description changes when enabled."
  }
}

run "replacement" {
  command = plan

  variables {
    default_security_group = { name = "example-sg", description = "Updated", description_hash_enabled = true }
  }

  assert {
    condition     = module.security_group[0].name == "example-sg-${substr(sha256("Updated"), 0, 12)}"
    error_message = "The security group name must track description changes when enabled."
  }
}

run "reject_long_base_name" {
  command = plan

  variables {
    default_security_group = { name = join("", [for i in range(243) : "a"]), description_hash_enabled = true }
  }

  expect_failures = [var.default_security_group]
}
