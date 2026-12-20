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

run "omit_pool_in_region" {
  command = plan

  assert {
    condition     = aws_lb.this.customer_owned_ipv4_pool == null
    error_message = "Regional ALBs must not receive a customer-owned pool."
  }
}

run "single_outpost" {
  command = plan

  variables {
    network_mapping          = { use1-az1 = { subnet = "subnet-0123456789abcdef0" } }
    customer_owned_ipv4_pool = "ipv4pool-coip-0123456789abcdef0"
    is_public                = true
  }

  override_data {
    target = data.aws_subnet.this["use1-az1"]
    values = { vpc_id = "vpc-0123456789abcdef0", availability_zone_id = "use1-az1", outpost_arn = "arn:aws:outposts:us-east-1:123456789012:outpost/op-0123456789abcdef0" }
  }

  assert {
    condition     = aws_lb.this.customer_owned_ipv4_pool == var.customer_owned_ipv4_pool
    error_message = "The configured pool must reach the Outpost load balancer."
  }
}

run "reject_multiple_subnets" {
  command = plan

  variables {
    customer_owned_ipv4_pool = "ipv4pool-coip-0123456789abcdef0"
  }

  override_data {
    target = data.aws_subnet.this["use1-az1"]
    values = { vpc_id = "vpc-0123456789abcdef0", availability_zone_id = "use1-az1", outpost_arn = "arn:aws:outposts:us-east-1:123456789012:outpost/op-0123456789abcdef0" }
  }

  expect_failures = [var.customer_owned_ipv4_pool]
}

run "reject_regional_subnet" {
  command = plan

  variables {
    network_mapping          = { use1-az1 = { subnet = "subnet-0123456789abcdef0" } }
    customer_owned_ipv4_pool = "ipv4pool-coip-0123456789abcdef0"
  }

  override_data {
    target = data.aws_subnet.this["use1-az1"]
    values = { vpc_id = "vpc-0123456789abcdef0", availability_zone_id = "use1-az1", outpost_arn = "" }
  }

  expect_failures = [var.customer_owned_ipv4_pool]
}
