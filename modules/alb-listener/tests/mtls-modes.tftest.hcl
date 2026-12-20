mock_provider "aws" {}

variables {
  region              = "us-east-1"
  telemetry           = { enabled = false }
  resource_group      = { enabled = false }
  load_balancer       = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/example/0123456789abcdef"
  port                = 443
  protocol            = "HTTPS"
  tls                 = { certificate = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012" }
  default_action_type = "FIXED_RESPONSE"
}

run "passthrough_omits_verify_settings" {
  command = plan

  variables {
    mtls = {
      mode                             = "PASSTHROUGH"
      trust_store                      = "arn:aws:elasticloadbalancing:us-east-1:123456789012:truststore/example/0123456789abcdef"
      ignore_client_certificate_expiry = true
      advertise_trust_store_ca_names   = true
    }
  }

  assert {
    condition = (
      aws_lb_listener.this.mutual_authentication[0].mode == "passthrough" &&
      aws_lb_listener.this.mutual_authentication[0].trust_store_arn == null &&
      aws_lb_listener.this.mutual_authentication[0].ignore_client_certificate_expiry == null
    )
    error_message = "Passthrough mode must omit the trust store and expiry settings."
  }
}

run "verify_uses_trust_store" {
  command = plan

  variables {
    mtls = {
      mode                           = "VERIFY"
      trust_store                    = "arn:aws:elasticloadbalancing:us-east-1:123456789012:truststore/example/0123456789abcdef"
      advertise_trust_store_ca_names = true
    }
  }

  assert {
    condition = (
      output.mtls.trust_store == var.mtls.trust_store &&
      output.mtls.ignore_client_certificate_expiry == false &&
      output.mtls.advertise_trust_store_ca_names == "on"
    )
    error_message = "Verify mode must retain its trust store and certificate settings."
  }
}

run "verify_requires_trust_store" {
  command = plan

  variables {
    mtls = { mode = "VERIFY" }
  }

  expect_failures = [var.mtls]
}

run "https_explicitly_disables_mtls" {
  command = plan

  assert {
    condition = (
      aws_lb_listener.this.mutual_authentication[0].mode == "off" &&
      output.mtls.mode == "OFF" &&
      output.mtls.trust_store == null
    )
    error_message = "HTTPS listeners must explicitly turn off mutual authentication by default."
  }
}

run "http_omits_mtls" {
  command = plan

  variables {
    protocol = "HTTP"
    port     = 80
    tls      = {}
  }

  assert {
    condition     = output.mtls.mode == "OFF" && output.mtls.trust_store == null
    error_message = "HTTP listeners must not require mutual authentication."
  }
}
