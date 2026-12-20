output "organization_id" {
  description = "ID of the AWS Organization, the value RCPs compare against aws:PrincipalOrgID"
  value       = aws_organizations_organization.this.id
}

output "organization_root_id" {
  description = "ID of the Organization's root, the parent of the Workloads OU"
  value       = aws_organizations_organization.this.roots[0].id
}

output "workloads_ou_id" {
  description = "ID of the Workloads OU, the attachment target for every SCP and RCP"
  value       = aws_organizations_organizational_unit.workloads.id
}

output "break_glass_role_arn" {
  description = "ARN of the break-glass role in the workload account, exempt from every SCP"
  value       = aws_iam_role.break_glass.arn
}

output "scp_ids" {
  description = "IDs of the service control policies, by the name local.attached_scps uses, for detaching one by hand with aws organizations detach-policy"
  value = {
    baseline                 = aws_organizations_policy.scp_baseline.id
    no_long_term_credentials = aws_organizations_policy.scp_no_long_term_credentials.id
    region                   = aws_organizations_policy.scp_region.id
    github_app_key           = aws_organizations_policy.scp_github_app_key.id
  }
}

output "attached_scps" {
  description = "SCPs attached to the Workloads OU, besides FullAWSAccess"
  value       = local.attached_scps
}
