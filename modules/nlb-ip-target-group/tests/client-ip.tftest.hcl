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

run "tcp_default" {
  command = plan

  variables {
    protocol = "TCP"
  }

  assert {
    condition     = tobool(aws_lb_target_group.this.preserve_client_ip) == false
    error_message = "The default must match the target type."
  }
}

run "tls_default" {
  command = plan

  variables {
    protocol = "TLS"
  }

  assert {
    condition     = tobool(aws_lb_target_group.this.preserve_client_ip) == false
    error_message = "The default must match the target type."
  }
}

run "explicit_override" {
  command = plan

  variables {
    preserve_client_ip = true
  }

  assert {
    condition     = tobool(aws_lb_target_group.this.preserve_client_ip) == true
    error_message = "Explicit client IP settings must take precedence for TCP."
  }
}
