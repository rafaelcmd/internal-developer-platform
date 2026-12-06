# Management account, through the OrgAdmin permission set. allowed_account_ids
# stops a plan from running against the wrong account if the profile resolves
# somewhere else.
provider "aws" {
  region              = var.aws_region
  profile             = var.aws_profile
  allowed_account_ids = [local.management_account_id]
}

# Workload account, through the break-glass role this stack also manages. SCPs
# exempt that role, so a guardrail defined here cannot lock this stack out of
# the account it protects.
provider "aws" {
  alias               = "workload"
  region              = var.aws_region
  profile             = var.aws_profile
  allowed_account_ids = [local.workload_account_id]

  assume_role {
    role_arn     = local.break_glass_role_arn
    session_name = "terraform-live-org"
  }
}
