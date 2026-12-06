# The AWS Organization that holds the platform's accounts, its Workloads OU and
# the workload account itself. SCPs and RCPs attach to the OU, so they reach
# every principal and resource in 413703165862 but never the management account.
# These resources were created in the console and are imported here; this stack
# is applied by hand and is not part of Platform Up/Down. See docs/adr/0010.

import {
  to = aws_organizations_organization.this
  id = "o-td4ae0kmcz"
}

resource "aws_organizations_organization" "this" {
  feature_set = "ALL"

  enabled_policy_types = [
    "RESOURCE_CONTROL_POLICY",
    "SERVICE_CONTROL_POLICY",
  ]

  # Identity Center needs trusted access to the Organization; leaving it out of
  # this list makes the apply disable it.
  aws_service_access_principals = [
    "sso.amazonaws.com",
  ]

  # The providers' allowed_account_ids and the break-glass trust policy both read
  # local.management_account_id, so a typo there would point them at the wrong
  # account.
  lifecycle {
    postcondition {
      condition     = self.master_account_id == local.management_account_id
      error_message = "local.management_account_id does not match the Organization's management account."
    }
  }
}

import {
  to = aws_organizations_organizational_unit.workloads
  id = "ou-olsa-hv6t70lx"
}

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "Workloads"
  parent_id = aws_organizations_organization.this.roots[0].id

  tags = local.tags
}

import {
  to = aws_organizations_account.dev
  id = local.workload_account_id
}

# Destroying this resource removes the account from the Organization, or closes
# it when close_on_deletion is true; either way the platform loses its guardrails
# or its only workload account.
resource "aws_organizations_account" "dev" {
  name              = "idp-dev"
  email             = var.workload_account_email
  parent_id         = aws_organizations_organizational_unit.workloads.id
  close_on_deletion = false

  lifecycle {
    prevent_destroy = true
    # Both are inputs to account creation only, and the API cannot read them
    # back. The account was invited, so it never had either.
    ignore_changes = [role_name, iam_user_access_to_billing]
  }
}
