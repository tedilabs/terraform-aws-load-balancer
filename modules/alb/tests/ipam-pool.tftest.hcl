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

run "no_pool_by_default" {
  command = plan

  assert {
    condition     = length(aws_lb.this.ipam_pools) == 0
    error_message = "The IPAM block must be omitted by default."
  }
}

run "public_pool" {
  command = plan

  variables {
    is_public         = true
    ipv4_ipam_pool_id = "ipam-pool-0123456789abcdef0"
  }

  assert {
    condition     = one(aws_lb.this.ipam_pools).ipv4_ipam_pool_id == var.ipv4_ipam_pool_id
    error_message = "The pool ID must reach the ALB."
  }
}

run "reject_internal_pool" {
  command = plan

  variables {
    ipv4_ipam_pool_id = "ipam-pool-0123456789abcdef0"
  }

  expect_failures = [var.ipv4_ipam_pool_id]
}

run "reject_empty_pool" {
  command = plan

  variables {
    is_public         = true
    ipv4_ipam_pool_id = ""
  }

  expect_failures = [var.ipv4_ipam_pool_id]
}
