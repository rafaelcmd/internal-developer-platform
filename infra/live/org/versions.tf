terraform {
  # import blocks need 1.5; 1.6 matches the other stacks.
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # RESOURCE_CONTROL_POLICY in enabled_policy_types needs 5.78 or later.
      version = "~> 5.80"
    }
  }
}
