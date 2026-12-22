mock_provider "aws" {
  mock_data "aws_vpc" {
    defaults = {
      cidr_block_associations = [{ cidr_block = "10.0.0.0/16" }]
      ipv6_cidr_block         = "2001:db8::/56"
    }
  }
}

variables {
  name           = "example"
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
  vpc_id         = "vpc-0123456789abcdef0"
  port           = 443
  protocol       = "TCP"
}

run "tcp_draining" {
  command = plan

  variables {
    on_unhealthy = { connection_termination_enabled = false, draining_interval = 180 }
  }

  assert {
    condition     = output.attributes.on_unhealthy.draining_interval == 180
    error_message = "TCP must honor the configured unhealthy draining interval."
  }
}

run "tls_defaults" {
  command = plan

  variables {
    protocol = "TLS"
  }

  assert {
    condition     = output.attributes.on_unhealthy.connection_termination_enabled
    error_message = "Unhealthy TLS targets must terminate connections by default."
  }
}

run "tcp_quic_omits_block" {
  command = plan

  variables {
    protocol = "TCP_QUIC"
  }

  assert {
    condition     = length(aws_lb_target_group.this.target_health_state) == 0 && output.attributes.on_unhealthy == null
    error_message = "TCP_QUIC must omit the unsupported block and report no settings."
  }
}

run "reject_tcp_quic_settings" {
  command = plan

  variables {
    protocol     = "TCP_QUIC"
    on_unhealthy = { connection_termination_enabled = false, draining_interval = 180 }
  }

  expect_failures = [var.on_unhealthy]
}
