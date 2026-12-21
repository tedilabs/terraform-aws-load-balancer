resource "aws_acm_certificate" "new" {
  domain_name       = "api.example.com"
  validation_method = "DNS"
}

locals {
  tls = {
    certificate                    = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012"
    additional_certificates        = ["arn:aws:acm:us-east-1:876543219012:certificate/12345678-1234-1234-1234-123456789012"]
    additional_certificates_by_key = { api = aws_acm_certificate.new.arn }
  }
}

module "alb" {
  source = "../../.."

  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
  load_balancer  = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/example/0123456789abcdef"
  port           = 443
  protocol       = "HTTPS"

  default_action_type = "FIXED_RESPONSE"
  tls                 = local.tls
}

module "nlb" {
  source = "../../../../nlb-listener"

  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
  load_balancer  = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/net/example/0123456789abcdef"
  port           = 443
  protocol       = "TLS"

  default_action_type       = "FORWARD"
  default_action_parameters = { target_group = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef" }
  tls                       = local.tls
}

output "alb_certificates" {
  value = module.alb.tls.additional_certificates
}

output "nlb_certificates" {
  value = module.nlb.tls.additional_certificates
}
