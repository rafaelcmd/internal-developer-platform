locals {
  management_account_id = "644015057090"
  workload_account_id   = "413703165862"

  # Every SCP exempts this role by name, and the workload provider assumes it.
  break_glass_role_name = "OrganizationAccountAccessRole"
  break_glass_role_arn  = "arn:aws:iam::${local.workload_account_id}:role/${local.break_glass_role_name}"

  # Organizations resources only. The account and the break-glass role carry no
  # tags today, and adding them would break the no-op plan the imports require.
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
    Workspace   = "org"
  }
}
