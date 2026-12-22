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

run "no_web_acl" {
  command = plan

  variables {
    waf = { association_create_timeout = "15m" }
  }

  assert {
    condition     = length(aws_wafv2_web_acl_association.this) == 0
    error_message = "A timeout must not create an association."
  }
}

run "custom_timeout" {
  command = plan

  variables {
    waf = {
      web_acl                    = "arn:aws:wafv2:us-east-1:123456789012:regional/webacl/example/01234567-89ab-cdef-0123-456789abcdef"
      association_create_timeout = "15m"
    }
    timeouts = { create = "20m" }
  }

  assert {
    condition     = aws_wafv2_web_acl_association.this[0].timeouts.create == "15m" && aws_lb.this.timeouts.create == "20m"
    error_message = "The association and load balancer must use separate timeouts."
  }
}
