mock_provider "aws" {}

# Run with -var=priority_from_resource=true to reproduce the invalid for_each key.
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
