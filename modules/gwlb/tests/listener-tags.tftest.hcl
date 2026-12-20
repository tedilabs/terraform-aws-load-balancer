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

variables {
  name            = "example"
  region          = "us-east-1"
  telemetry       = { enabled = false }
  resource_group  = { enabled = false }
  network_mapping = { use1-az1 = { subnet = "subnet-0123456789abcdef0" } }
}

run "module_tags" {
  command = plan

  variables {
    listeners = [{ port = 6081, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }]
    tags      = { Team = "platform" }
  }

  assert {
    condition     = aws_lb_listener.this[0].tags["module.terraform.io/instance"] == "example" && aws_lb_listener.this[0].tags["Name"] == "example/GENEVE:6081" && aws_lb_listener.this[0].tags["Team"] == "platform"
    error_message = "Expected listener name, instance and custom tags."
  }
}

run "disabled_module_tags" {
  command = plan

  variables {
    listeners           = [{ port = 6081, target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/blue/0123456789abcdef" }]
    module_tags_enabled = false
    tags                = { Name = "custom" }
  }

  assert {
    condition     = length(aws_lb_listener.this[0].tags) == 1 && aws_lb_listener.this[0].tags["Name"] == "custom"
    error_message = "Expected only the custom name."
  }
}
