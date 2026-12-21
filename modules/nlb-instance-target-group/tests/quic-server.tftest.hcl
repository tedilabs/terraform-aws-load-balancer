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

run "quic_targets" {
  command = plan

  variables {
    protocol = "QUIC"
    targets  = [{ instance = "i-0123456789abcdef0", quic_server = "0x1234567890abcdef" }, { instance = "i-0123456789abcdef1", quic_server = "0x1234567890abcde0" }]
  }

  assert {
    condition     = aws_lb_target_group_attachment.this["i-0123456789abcdef0"].quic_server_id == "0x1234567890abcdef"
    error_message = "The QUIC ID must be forwarded to AWS."
  }
}

run "tcp_quic_targets" {
  command = plan

  variables {
    protocol = "TCP_QUIC"
    targets  = [{ instance = "i-0123456789abcdef0", quic_server = "0x1234567890abcdef" }, { instance = "i-0123456789abcdef1", quic_server = "0x1234567890abcde0" }]
  }

  assert {
    condition     = aws_lb_target_group_attachment.this["i-0123456789abcdef0"].quic_server_id == "0x1234567890abcdef"
    error_message = "The QUIC ID must be forwarded to AWS."
  }
}

run "reject_missing" {
  command = plan

  variables {
    protocol = "QUIC"
    targets  = [{ instance = "i-0123456789abcdef0" }]
  }

  expect_failures = [var.targets]
}

run "reject_bad_format" {
  command = plan

  variables {
    protocol = "TCP_QUIC"
    targets  = [{ instance = "i-0123456789abcdef0", quic_server = "0x1234567890ABCDEf" }]
  }

  expect_failures = [var.targets]
}

run "reject_duplicate" {
  command = plan

  variables {
    protocol = "QUIC"
    targets  = [{ instance = "i-0123456789abcdef0", quic_server = "0x1234567890abcdef" }, { instance = "i-0123456789abcdef1", quic_server = "0x1234567890abcdef" }]
  }

  expect_failures = [var.targets]
}

run "reject_unexpected_tls" {
  command = plan

  variables {
    protocol = "TLS"
    targets  = [{ instance = "i-0123456789abcdef0", quic_server = "0x1234567890abcdef" }]
  }

  expect_failures = [var.targets]
}

run "reject_ipv6" {
  command = plan

  variables {
    protocol        = "QUIC"
    ip_address_type = "IPV6"
  }

  expect_failures = [var.ip_address_type]
}
