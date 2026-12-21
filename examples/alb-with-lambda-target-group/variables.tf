variable "lambda_function" {
  description = "(Required) The ARN of an existing Lambda function that handles ALB requests in the same AWS account in `us-east-1`. The ARN can include an alias or version."
  type        = string
  nullable    = false
}
