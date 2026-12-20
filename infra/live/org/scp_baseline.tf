# SCP that protects the Organization, the audit trail and the break-glass role
# in every Workloads account. The security stack manages the trail and its
# bucket, so it may change them but never stop, delete or redirect them. The
# break-glass role is exempt from every SCP, so this policy also stops anyone
# else from rewriting it to trust themselves.

data "aws_iam_policy_document" "scp_baseline" {
  statement {
    sid       = "DenyLeavingOrganization"
    effect    = "Deny"
    actions   = ["organizations:LeaveOrganization"]
    resources = ["*"]

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = local.scp_exempt_principal_arns
    }
  }

  # UpdateTrail and CreateTrail stay allowed: github-actions-tf-security owns
  # the trail's configuration.
  statement {
    sid    = "DenyStoppingAuditTrail"
    effect = "Deny"
    actions = [
      "cloudtrail:DeleteTrail",
      "cloudtrail:PutEventSelectors",
      "cloudtrail:PutInsightSelectors",
      "cloudtrail:StopLogging",
    ]
    resources = ["*"]

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = local.scp_exempt_principal_arns
    }
  }

  statement {
    sid       = "DenyDeletingAccessAnalyzers"
    effect    = "Deny"
    actions   = ["access-analyzer:DeleteAnalyzer"]
    resources = ["*"]

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = local.scp_exempt_principal_arns
    }
  }

  # This also blocks the security stack from changing the bucket's policy or
  # lifecycle rules, so a new cloudtrail_log_retention_days is applied through
  # the break-glass role.
  statement {
    sid    = "DenyTamperingWithTrailBucket"
    effect = "Deny"
    actions = [
      "s3:DeleteBucket",
      "s3:DeleteBucketPolicy",
      "s3:PutBucketPolicy",
      "s3:PutLifecycleConfiguration",
    ]
    resources = ["arn:aws:s3:::${var.project}-cloudtrail-*"]

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = local.scp_exempt_principal_arns
    }
  }

  # The workload provider in this stack assumes the break-glass role, so the
  # exemption leaves Terraform able to manage it.
  statement {
    sid    = "DenyChangingBreakGlassRole"
    effect = "Deny"
    actions = [
      "iam:AttachRolePolicy",
      "iam:DeleteRole",
      "iam:DeleteRolePermissionsBoundary",
      "iam:DeleteRolePolicy",
      "iam:DetachRolePolicy",
      "iam:PutRolePermissionsBoundary",
      "iam:PutRolePolicy",
      "iam:UpdateAssumeRolePolicy",
      "iam:UpdateRole",
    ]
    resources = ["arn:aws:iam::*:role/${local.break_glass_role_name}"]

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = local.scp_exempt_principal_arns
    }
  }
}

# minified_json because the 5,120 character limit counts whitespace.
resource "aws_organizations_policy" "scp_baseline" {
  name        = "idp-baseline"
  description = "Protects the Organization membership, CloudTrail, Access Analyzer and the break-glass role"
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.scp_baseline.minified_json

  tags = local.tags
}

resource "aws_organizations_policy_attachment" "scp_baseline" {
  count = contains(local.attached_scps, "baseline") ? 1 : 0

  policy_id = aws_organizations_policy.scp_baseline.id
  target_id = aws_organizations_organizational_unit.workloads.id
}

# A misspelled name in local.attached_scps would leave a policy detached while
# the gate is run as if it were attached.
check "attached_scps_are_known" {
  assert {
    condition     = length(setsubtract(local.attached_scps, ["baseline", "no_long_term_credentials", "region", "github_app_key"])) == 0
    error_message = "local.attached_scps holds a name with no matching SCP."
  }
}
