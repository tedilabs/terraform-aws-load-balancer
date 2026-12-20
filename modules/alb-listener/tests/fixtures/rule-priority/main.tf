variable "priority_from_resource" {
  type    = bool
  default = false
}

resource "terraform_data" "priority" {
  input = 10
}

resource "aws_lb_target_group" "api" {
  name     = "api"
  protocol = "HTTP"
  port     = 80
  vpc_id   = "vpc-0123456789abcdef0"
}

module "alb" {
  source = "../../.."

  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
  load_balancer  = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/example/0123456789abcdef"
  port           = 80
  protocol       = "HTTP"

  default_action_type = "FIXED_RESPONSE"
  rules = [{
    priority    = var.priority_from_resource ? terraform_data.priority.output : 10
    conditions  = [{ type = "PATH", values = ["/api/*"] }]
    action_type = "FORWARD"
    action_parameters = {
      target_group = aws_lb_target_group.api.arn
    }
  }]
}

output "rules" {
  value = module.alb.rules
}
