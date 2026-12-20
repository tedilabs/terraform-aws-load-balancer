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

run "listener_rule_with_regex" {
  command = plan

  variables {
    listeners = [{
      port                = 80
      protocol            = "HTTP"
      default_action_type = "FIXED_RESPONSE"
      rules = [{
        priority          = 10
        conditions        = [{ type = "PATH", regex_values = ["^/api/.*$"] }]
        action_type       = "FIXED_RESPONSE"
        action_parameters = { status_code = 403 }
      }]
    }]
  }

  assert {
    condition     = module.listener["80"].rules["10"].conditions[0].regex_values[0] == "^/api/.*$"
    error_message = "The ALB module must forward regular expressions to the listener."
  }
}
