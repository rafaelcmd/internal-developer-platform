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
