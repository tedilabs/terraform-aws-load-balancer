mock_provider "aws" {}

variables {
  name           = "example"
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
}

run "unqualified" {
  command = plan

  variables {
    targets = [{ lambda_function = "arn:aws:lambda:us-east-1:123456789012:function:handler" }]
  }

  assert {
    condition = (
      aws_lb_target_group_attachment.this[0].target_id == "arn:aws:lambda:us-east-1:123456789012:function:handler" &&
      aws_lambda_permission.this[0].function_name == "arn:aws:lambda:us-east-1:123456789012:function:handler" &&
      aws_lambda_permission.this[0].qualifier == null
    )
    error_message = "The attachment and permission must refer to the same Lambda function and qualifier."
  }
}

run "alias" {
  command = plan

  variables {
    targets = [{ lambda_function = "arn:aws:lambda:us-east-1:123456789012:function:handler:live" }]
  }

  assert {
    condition = (
      aws_lb_target_group_attachment.this[0].target_id == "arn:aws:lambda:us-east-1:123456789012:function:handler:live" &&
      aws_lambda_permission.this[0].function_name == "arn:aws:lambda:us-east-1:123456789012:function:handler" &&
      aws_lambda_permission.this[0].qualifier == "live"
    )
    error_message = "The attachment and permission must refer to the same Lambda function and qualifier."
  }
}

run "version" {
  command = plan

  variables {
    targets = [{ lambda_function = "arn:aws:lambda:us-east-1:123456789012:function:handler:3" }]
  }

  assert {
    condition = (
      aws_lb_target_group_attachment.this[0].target_id == "arn:aws:lambda:us-east-1:123456789012:function:handler:3" &&
      aws_lambda_permission.this[0].function_name == "arn:aws:lambda:us-east-1:123456789012:function:handler" &&
      aws_lambda_permission.this[0].qualifier == "3"
    )
    error_message = "The attachment and permission must refer to the same Lambda function and qualifier."
  }
}

run "no_target" {
  command = plan

  assert {
    condition     = length(aws_lambda_permission.this) == 0 && length(aws_lb_target_group_attachment.this) == 0
    error_message = "An empty target group needs no registration or permission."
  }
}
