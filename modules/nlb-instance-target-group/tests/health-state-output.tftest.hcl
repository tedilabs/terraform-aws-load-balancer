mock_provider "aws" {}

variables {
  name           = "example"
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
  vpc_id         = "vpc-0123456789abcdef0"
  port           = 443
  protocol       = "TCP"
}

run "udp_empty_health_state" {
  command = plan

  variables {
    protocol = "UDP"
  }

  assert {
    condition     = length(aws_lb_target_group.this.target_health_state) == 0 && output.attributes.on_unhealthy == null
    error_message = "UDP has no unhealthy connection settings."
  }
}

run "tcp_health_state" {
  command = plan

  variables {
    on_unhealthy = { connection_termination_enabled = false, draining_interval = 45 }
  }

  assert {
    condition = (
      length(aws_lb_target_group.this.target_health_state) == 1 &&
      !output.attributes.on_unhealthy.connection_termination_enabled &&
      output.attributes.on_unhealthy.draining_interval == 45
    )
    error_message = "A populated TCP health state must retain both settings."
  }
}
