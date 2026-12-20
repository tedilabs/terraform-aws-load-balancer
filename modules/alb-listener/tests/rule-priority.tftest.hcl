mock_provider "aws" {}

# Terraform cannot catch invalid for_each keys with expect_failures.
# To reproduce "Invalid for_each argument" with the same pending ARN, run:
# terraform test -filter=tests/rule-priority.tftest.hcl -var=priority_from_resource=true
run "known_priority_pending_target" {
  command = plan

  providers = { aws = aws }

  module {
    source = "./tests/fixtures/rule-priority"
  }

  assert {
    condition     = one(keys(output.rules)) == "10"
    error_message = "A target group created in this plan must not change the listener rule key."
  }
}
