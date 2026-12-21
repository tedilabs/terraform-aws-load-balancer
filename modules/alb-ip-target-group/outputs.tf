output "region" {
  description = "The AWS region this module resources resides in."
  value       = aws_lb_target_group.this.region
}

output "load_balancers" {
  description = "The ARNs (Amazon Resource Name) of the load balancers associated with the target group."
  value       = aws_lb_target_group.this.load_balancer_arns
}

output "arn" {
  description = "The Amazon Resource Name (ARN) of the target group."
  value       = aws_lb_target_group.this.arn
}

output "arn_suffix" {
  description = "The ARN suffix for use with CloudWatch Metrics."
  value       = aws_lb_target_group.this.arn_suffix
}

output "id" {
  description = "The ID of the target group."
  value       = aws_lb_target_group.this.id
}

output "name" {
  description = "The name of the target group."
  value       = aws_lb_target_group.this.name
}

output "vpc_id" {
  description = "The ID of the VPC which the target group belongs to."
  value       = aws_lb_target_group.this.vpc_id
}

output "type" {
  description = "The target type of the target group."
  value       = upper(aws_lb_target_group.this.target_type)
}

output "ip_address_type" {
  description = "The type of IP addresses used by the target group."
  value       = upper(aws_lb_target_group.this.ip_address_type)
}

output "port" {
  description = "The port number on which targets receive traffic."
  value       = aws_lb_target_group.this.port
}

output "protocol" {
  description = "The protocol to use to connect with the target."
  value       = aws_lb_target_group.this.protocol
}

output "protocol_version" {
  description = "The protocol version to use to send requests to targets."
  value       = aws_lb_target_group.this.protocol_version
}

output "targets" {
  description = "A list of registered IP targets with their ports and Availability Zones. `is_external` indicates whether the IP address is outside the VPC."
  value = [
    for key, target in aws_lb_target_group_attachment.this : {
      ip_address        = target.target_id
      port              = target.port
      availability_zone = target.availability_zone
      is_external       = local.targets[key].is_external
    }
  ]
}

output "attributes" {
  description = "Attributes of the IP target group of application load balancer."
  value = {
    deregistration_delay = tonumber(aws_lb_target_group.this.deregistration_delay)
    load_balancing = {
      algorithm = upper(aws_lb_target_group.this.load_balancing_algorithm_type)
      anomaly_mitigation_enabled = (var.load_balancing.algorithm == "WEIGHTED_RANDOM"
        ? var.load_balancing.anomaly_mitigation_enabled
        : null
      )
      cross_zone_strategy = var.load_balancing.cross_zone_strategy
      slow_start_duration = aws_lb_target_group.this.slow_start
      stickiness = {
        enabled  = aws_lb_target_group.this.stickiness[0].enabled
        type     = upper(aws_lb_target_group.this.stickiness[0].type)
        duration = aws_lb_target_group.this.stickiness[0].cookie_duration
        cookie   = aws_lb_target_group.this.stickiness[0].cookie_name
      }
    }
  }
}

output "dns_failover_condition" {
  description = "The configuration for DNS failover requirements."
  value = {
    min_healthy_targets = {
      count = (aws_lb_target_group.this.target_group_health[0].dns_failover[0].minimum_healthy_targets_count != "off"
        ? tonumber(aws_lb_target_group.this.target_group_health[0].dns_failover[0].minimum_healthy_targets_count)
        : 0
      )
      percentage = (aws_lb_target_group.this.target_group_health[0].dns_failover[0].minimum_healthy_targets_percentage != "off"
        ? tonumber(aws_lb_target_group.this.target_group_health[0].dns_failover[0].minimum_healthy_targets_percentage)
        : 0
      )
    }
  }
}

output "unhealthy_state_routing_condition" {
  description = "The configuration for unhealthy state routing requirements."
  value = {
    min_healthy_targets = {
      count = tonumber(aws_lb_target_group.this.target_group_health[0].unhealthy_state_routing[0].minimum_healthy_targets_count)
      percentage = (aws_lb_target_group.this.target_group_health[0].unhealthy_state_routing[0].minimum_healthy_targets_percentage != "off"
        ? tonumber(aws_lb_target_group.this.target_group_health[0].unhealthy_state_routing[0].minimum_healthy_targets_percentage)
        : 0
      )
    }
  }
}

output "target_optimizer" {
  description = "The Target Optimizer configuration of the target group."
  value = {
    target_control_port = aws_lb_target_group.this.target_control_port
  }
}

output "health_check" {
  description = "Health Check configuration of the target group."
  value = {
    protocol      = aws_lb_target_group.this.health_check[0].protocol
    port          = aws_lb_target_group.this.health_check[0].port
    path          = aws_lb_target_group.this.health_check[0].path
    success_codes = aws_lb_target_group.this.health_check[0].matcher

    healthy_threshold   = aws_lb_target_group.this.health_check[0].healthy_threshold
    unhealthy_threshold = aws_lb_target_group.this.health_check[0].unhealthy_threshold
    interval            = aws_lb_target_group.this.health_check[0].interval
    timeout             = aws_lb_target_group.this.health_check[0].timeout
  }
}

output "resource_group" {
  description = "The resource group created to manage resources in this module."
  value = merge(
    {
      enabled = var.resource_group.enabled && var.module_tags_enabled
    },
    (var.resource_group.enabled && var.module_tags_enabled
      ? {
        arn  = module.resource_group[0].arn
        name = module.resource_group[0].name
      }
      : {}
    )
  )
}

# output "debug" {
#   value = {
#     target_group = {
#       for k, v in aws_lb_target_group.this :
#       k => v
#       if !contains(["id", "arn", "arn_suffix", "name", "tags", "tags_all", "deregistration_delay", "health_check", "port", "protocol", "protocol_version", "region", "ip_address_type", "lambda_multi_value_headers_enabled", "name_prefix", "vpc_id", "target_type", "load_balancing_algorithm_type", "load_balancing_anomaly_mitigation", "load_balancing_cross_zone_enabled", "slow_start", "load_balancer_arns", "stickiness", "proxy_protocol_v2", "preserve_client_ip", "connection_termination", "target_control_port", "target_failover", "target_health_state", "target_group_health"], k)
#     }
#     targets = [
#       for target in aws_lb_target_group_attachment.this : {
#         for k, v in target :
#         k => v
#         if !contains(["region", "target_group_arn", "target_id", "port", "quic_server_id"], k)
#       }
#     ]
#   }
# }
