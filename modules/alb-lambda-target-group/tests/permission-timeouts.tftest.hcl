mock_provider "aws" {}

variables {
  name           = "example"
  region         = "us-east-1"
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
}

run "defaults" {
  command = plan

  variables {
    targets = [{ lambda_function = "arn:aws:lambda:us-east-1:123456789012:function:handler" }]
  }

  assert {
    condition = (
      aws_lambda_permission.this[0].timeouts.create == "5m" &&
      aws_lambda_permission.this[0].timeouts.read == "5m" &&
      aws_lambda_permission.this[0].timeouts.delete == "5m"
    )
    error_message = "Permission timeout settings must be independent by operation."
  }
}

run "overrides" {
  command = plan

  variables {
    targets             = [{ lambda_function = "arn:aws:lambda:us-east-1:123456789012:function:handler" }]
    permission_timeouts = { create = "3m", read = "4m", delete = "7m" }
  }

  assert {
    condition = (
      aws_lambda_permission.this[0].timeouts.create == "3m" &&
      aws_lambda_permission.this[0].timeouts.read == "4m" &&
      aws_lambda_permission.this[0].timeouts.delete == "7m"
    )
    error_message = "Permission timeout settings must be independent by operation."
  }
}

run "partial" {
  command = plan

  variables {
    targets             = [{ lambda_function = "arn:aws:lambda:us-east-1:123456789012:function:handler" }]
    permission_timeouts = { read = "9m" }
  }

  assert {
    condition = (
      aws_lambda_permission.this[0].timeouts.create == "5m" &&
      aws_lambda_permission.this[0].timeouts.read == "9m" &&
      aws_lambda_permission.this[0].timeouts.delete == "5m"
    )
    error_message = "Permission timeout settings must be independent by operation."
  }
}

run "no_target" {
  command = plan

  variables {
    permission_timeouts = { create = "8m" }
  }

  assert {
    condition     = length(aws_lambda_permission.this) == 0
    error_message = "A timeout must not create a permission without a Lambda target."
  }
}
