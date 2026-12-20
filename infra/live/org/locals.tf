locals {
  management_account_id = "644015057090"
  workload_account_id   = "413703165862"

  # Every SCP exempts this role by name, and the workload provider assumes it.
  break_glass_role_name = "OrganizationAccountAccessRole"
  break_glass_role_arn  = "arn:aws:iam::${local.workload_account_id}:role/${local.break_glass_role_name}"

  # The pattern every SCP statement exempts with ArnNotLike aws:PrincipalArn.
  # The account is a wildcard so the exemption carries over to accounts that
  # join the Workloads OU later.
  scp_exempt_principal_arns = ["arn:aws:iam::*:role/${local.break_glass_role_name}"]

  # The only Region the platform runs in; scp_region.tf denies every other.
  allowed_region = "us-east-1"

  # SCPs attached to the Workloads OU. Every policy is created whatever this
  # list holds; a name added here attaches it. Add one at a time, and only after
  # the previous one passed the gate in IAM-phase-4-plan.md Step 6. Removing a
  # name detaches that policy, which is the rollback.
  # Valid names: baseline, no_long_term_credentials, region, github_app_key.
  attached_scps = ["baseline"]

  # Organizations resources only. The account and the break-glass role carry no
  # tags today, and adding them would break the no-op plan the imports require.
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
    Workspace   = "org"
  }
}
