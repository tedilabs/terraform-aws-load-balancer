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

run "reject_empty_mapping" {
  command = plan

  variables {
    network_mapping = {}
  }

  expect_failures = [var.network_mapping]
}

run "reject_single_regional_subnet" {
  command = plan

  variables {
    network_mapping = { use1-az1 = { subnet = "subnet-0123456789abcdef0" } }
  }

  override_data {
    target = data.aws_availability_zone.single[0]
    values = { zone_type = "availability-zone" }
  }

  override_data {
    target = data.aws_subnet.this["use1-az1"]
    values = { vpc_id = "vpc-0123456789abcdef0", availability_zone_id = "use1-az1", outpost_arn = "" }
  }

  expect_failures = [aws_lb.this]
}

run "allow_single_local_zone" {
  command = plan

  variables {
    network_mapping = { use1-az1 = { subnet = "subnet-0123456789abcdef0" } }
  }

  override_data {
    target = data.aws_availability_zone.single[0]
    values = { zone_type = "local-zone" }
  }

  override_data {
    target = data.aws_subnet.this["use1-az1"]
    values = { vpc_id = "vpc-0123456789abcdef0", availability_zone_id = "use1-az1", outpost_arn = "" }
  }
}

run "allow_single_outpost" {
  command = plan

  variables {
    network_mapping = { use1-az1 = { subnet = "subnet-0123456789abcdef0" } }
  }

  override_data {
    target = data.aws_availability_zone.single[0]
    values = { zone_type = "availability-zone" }
  }

  override_data {
    target = data.aws_subnet.this["use1-az1"]
    values = { vpc_id = "vpc-0123456789abcdef0", availability_zone_id = "use1-az1", outpost_arn = "arn:aws:outposts:us-east-1:123456789012:outpost/op-0123456789abcdef0" }
  }
}
