terraform {
  required_providers {
    aws = { source = "hashicorp/aws" }
  }
}

resource "terraform_data" "target" {
  for_each = { blue = "i-0123456789abcdef0", green = "i-0123456789abcdef1" }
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
      key      = key
      instance = target.output
    }
  ]
}
