terraform {
  required_providers {
    aws = { source = "hashicorp/aws" }
  }
}

resource "terraform_data" "target" {
  for_each = { blue = "10.0.0.12", green = "10.0.0.13" }
  input    = each.value
}

module "group" {
  source = "../../.."

  name           = "example"
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
  vpc_id         = "vpc-0123456789abcdef0"
  port           = 443
  protocol       = "HTTPS"

  targets = [
    for key, target in terraform_data.target : {
      key        = key
      ip_address = target.output
    }
  ]
}
