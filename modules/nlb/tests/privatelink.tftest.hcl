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

run "default_bypasses_inbound_rules" {
  command = plan

  assert {
    condition     = aws_lb.this.enforce_security_group_inbound_rules_on_private_link_traffic == "off"
    error_message = "Unexpected PrivateLink inbound rule evaluation setting."
  }
}

run "explicitly_enable" {
  command = plan

  variables {
    security_group_evaluation_on_privatelink_enabled = true
  }

  assert {
    condition     = aws_lb.this.enforce_security_group_inbound_rules_on_private_link_traffic == "on"
    error_message = "Unexpected PrivateLink inbound rule evaluation setting."
  }
}

run "explicitly_disable" {
  command = plan

  variables {
    security_group_evaluation_on_privatelink_enabled = false
  }

  assert {
    condition     = aws_lb.this.enforce_security_group_inbound_rules_on_private_link_traffic == "off"
    error_message = "Unexpected PrivateLink inbound rule evaluation setting."
  }
}

run "additional_group_only" {
  command = plan

  variables {
    default_security_group                           = { enabled = false }
    security_groups                                  = ["sg-0123456789abcdef0"]
    security_group_evaluation_on_privatelink_enabled = true
  }

  assert {
    condition     = aws_lb.this.enforce_security_group_inbound_rules_on_private_link_traffic == "on"
    error_message = "Unexpected PrivateLink inbound rule evaluation setting."
  }
}

run "without_groups" {
  command = plan

  variables {
    default_security_group                           = { enabled = false }
    security_group_evaluation_on_privatelink_enabled = true
  }

  # With no groups, the module omits the argument and the provider supplies the value.
  override_resource {
    target          = aws_lb.this
    override_during = plan
    values          = { enforce_security_group_inbound_rules_on_private_link_traffic = "off" }
  }

  assert {
    condition     = aws_lb.this.enforce_security_group_inbound_rules_on_private_link_traffic == "off"
    error_message = "Unexpected PrivateLink inbound rule evaluation setting."
  }
}
