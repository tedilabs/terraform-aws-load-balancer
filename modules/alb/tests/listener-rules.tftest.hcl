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

run "mixed_listener_rules" {
  command = plan

  variables {
    listeners = [
      {
        port                = 80
        protocol            = "HTTP"
        default_action_type = "FIXED_RESPONSE"
      },
      {
        port                = 8080
        protocol            = "HTTP"
        default_action_type = "FIXED_RESPONSE"
        rules = [
          {
            priority    = 10
            conditions  = [{ type = "HOST", values = ["example.com"] }]
            action_type = "FORWARD"
            action_parameters = {
              target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/alpha/0123456789abcdef"
            }
          },
          {
            priority = 20
            conditions = [
              { type = "PATH", values = ["/api/*"] },
              { type = "QUERY", values = [{ key = "version", value = "2" }] },
            ]
            action_type = "WEIGHTED_FORWARD"
            action_parameters = {
              targets = [
                { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/alpha/0123456789abcdef", weight = 3 },
                { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/beta/0123456789abcdef" },
              ]
            }
          },
        ]
      },
    ]
  }

  assert {
    condition = (
      length(module.listener["80"].rules) == 0 &&
      module.listener["8080"].rules["10"].action.forward.target_group.name == "alpha" &&
      module.listener["8080"].rules["20"].action.weighted_forward.targets[1].weight == 1 &&
      module.listener["8080"].rules["20"].conditions[0].values[0] == "/api/*" &&
      module.listener["8080"].rules["20"].conditions[1].values[0].key == "version"
    )
    error_message = "Each listener must preserve its own conditions, actions, and default target weights."
  }
}
