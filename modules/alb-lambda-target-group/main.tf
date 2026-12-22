locals {
  metadata = {
    package = "terraform-aws-load-balancer"
    version = trimspace(file("${path.module}/../../VERSION"))
    module  = basename(path.module)
    name    = var.name
  }
  module_tags = var.module_tags_enabled ? {
    "module.terraform.io/package"   = local.metadata.package
    "module.terraform.io/version"   = local.metadata.version
    "module.terraform.io/name"      = local.metadata.module
    "module.terraform.io/full-name" = "${local.metadata.package}/${local.metadata.module}"
    "module.terraform.io/instance"  = local.metadata.name
  } : {}
}


###################################################
# ALB Lambda Target Group
###################################################

# INFO: Not supported attributes
# - `connection_termination`
# - `deregistration_delay`
# - `ip_address_type`
# - `load_balancing_algorithm_type`
# - `load_balancing_anomaly_mitigation`
# - `load_balancing_cross_zone_enabled`
# - `preserve_client_ip`
# - `protocol`
# - `protocol_version`
# - `proxy_protocol_v2`
# - `port`
# - `slow_start`
# - `stickiness`
# - `target_control_port`
# - `target_failover`
# - `target_group_health`
# - `target_health_state`
# - `vpc_id`
resource "aws_lb_target_group" "this" {
  region = var.region

  name = var.name

  target_type = "lambda"


  ## Attributes
  lambda_multi_value_headers_enabled = var.multi_value_headers_enabled


  ## Health Check
  ## INFO: Not supported attributes
  # - `port`
  # - `protocol`
  health_check {
    enabled = var.health_check.enabled

    path    = var.health_check.path
    matcher = var.health_check.success_codes

    healthy_threshold   = var.health_check.healthy_threshold
    unhealthy_threshold = var.health_check.unhealthy_threshold
    interval            = var.health_check.interval
    timeout             = var.health_check.timeout
  }

  tags = merge(
    {
      "Name" = local.metadata.name
    },
    local.module_tags,
    var.tags,
  )
}


###################################################
# Attachment for ALB Lambda Target Group
###################################################

locals {
  lambda_function  = one(var.targets[*].lambda_function)
  lambda_qualifier = try(split(":", local.lambda_function)[7], null)
}

# INFO: Not supported attributes
# - `quic_server_id`
# - `port`
resource "aws_lb_target_group_attachment" "this" {
  count = length(var.targets) > 0 ? 1 : 0

  region = var.region

  target_group_arn = aws_lb_target_group.this.arn

  target_id         = local.lambda_function
  availability_zone = "all"

  depends_on = [
    aws_lambda_permission.this,
  ]
}


###################################################
# Permission for ALB Lambda Target Group
###################################################

resource "aws_lambda_permission" "this" {
  count = length(var.targets) > 0 ? 1 : 0

  region = var.region

  function_name = (local.lambda_qualifier != null
    ? trimsuffix(local.lambda_function, ":${local.lambda_qualifier}")
    : local.lambda_function
  )
  qualifier = local.lambda_qualifier

  statement_id_prefix = "AllowExecutionFromALB-"
  principal           = "elasticloadbalancing.amazonaws.com"
  action              = "lambda:InvokeFunction"
  source_arn          = aws_lb_target_group.this.arn
}
