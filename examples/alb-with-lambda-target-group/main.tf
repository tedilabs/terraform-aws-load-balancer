provider "aws" {
  region = "us-east-1"
}


data "aws_vpc" "default" {
  default = true
}

data "aws_subnet" "default" {
  for_each = toset(["use1-az1", "use1-az2"])

  availability_zone_id = each.key
  default_for_az       = true
}


###################################################
# Application Load Balancer
###################################################

module "alb" {
  source = "../../modules/alb"

  name = "tedilabs-alb-lambda"

  is_public = false
  vpc_id    = data.aws_vpc.default.id
  network_mapping = {
    for az, subnet in data.aws_subnet.default :
    az => {
      subnet = subnet.id
    }
  }

  default_security_group = {
    listener_ingress_ipv4_cidrs = [data.aws_vpc.default.cidr_block]
  }

  deletion_protection_enabled = false

  listeners = [{
    port                = 80
    protocol            = "HTTP"
    default_action_type = "FORWARD"
    default_action_parameters = {
      target_group = module.target_group.arn
    }
  }]
}


###################################################
# Lambda Target Group for Application Load Balancer
###################################################

module "target_group" {
  source = "../../modules/alb-lambda-target-group"

  name = "tedilabs-alb-lambda-tg"

  targets = [{
    lambda_function = var.lambda_function
  }]
}
