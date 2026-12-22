mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { zone_ids = ["use1-az1", "use1-az2"] }
  }
  mock_data "aws_subnet" {
    defaults = {
      vpc_id            = "vpc-0123456789abcdef0"
      availability_zone = "us-east-1a"
    }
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

run "without_web_acl" {
  command = plan

  assert {
    condition     = length(aws_wafv2_web_acl_association.this) == 0
    error_message = "An omitted Web ACL must not create an association."
  }
}

run "existing_web_acl" {
  command = plan

  variables {
    waf = { web_acl = "arn:aws:wafv2:us-east-1:123456789012:regional/webacl/example/01234567-89ab-cdef-0123-456789abcdef" }
  }

  assert {
    condition     = length(aws_wafv2_web_acl_association.this) == 1 && output.waf.web_acl == var.waf.web_acl
    error_message = "A known Web ACL ARN must continue to enable the association."
  }
}

run "disabled_association" {
  command = plan

  variables {
    waf = {
      association_enabled = false
      web_acl             = "arn:aws:wafv2:us-east-1:123456789012:regional/webacl/example/01234567-89ab-cdef-0123-456789abcdef"
    }
  }

  assert {
    condition     = length(aws_wafv2_web_acl_association.this) == 0
    error_message = "Disabling the association must override the ARN."
  }
}

run "new_web_acl" {
  command = plan

  providers = { aws = aws }

  module {
    source = "./tests/fixtures/new-web-acl"
  }
}

run "enabled_without_web_acl" {
  command = plan

  variables {
    waf = { association_enabled = true }
  }

  expect_failures = [var.waf]
}
