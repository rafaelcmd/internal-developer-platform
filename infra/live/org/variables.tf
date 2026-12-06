variable "aws_region" {
  description = "AWS region for both providers. Organizations and IAM are global; the region only sets the API endpoint."
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "Local AWS CLI profile for the OrgAdmin permission set in the management account, created with `aws configure sso`"
  type        = string
  default     = "idp-management"
}

variable "project" {
  description = "Project name, used for tagging"
  type        = string
  default     = "internal-developer-platform"
}

variable "environment" {
  description = "Environment name, used for tagging"
  type        = string
  default     = "shared"
}

# The root user's sign-in name, so it stays out of the repository. The
# workspace runs in Local execution mode, which ignores HCP Terraform
# variables: set it in a gitignored *.auto.tfvars file (see
# org.auto.tfvars.example) or as TF_VAR_workload_account_email.
variable "workload_account_email" {
  description = "Root user email of the workload account. Must match the account's current email, or the plan tries to change it."
  type        = string

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.workload_account_email))
    error_message = "workload_account_email must be an email address."
  }
}
