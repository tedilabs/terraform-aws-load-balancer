variable "lambda_function" {
  description = "ARN of an existing ALB-compatible Lambda function in this account in us-east-1. Use an unqualified ARN such as arn:aws:lambda:us-east-1:123456789012:function:handler or append :live for an alias or :3 for a version."
  type        = string
  nullable    = false
}
