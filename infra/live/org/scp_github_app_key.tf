# SCP that keeps the scaffolder's GitHub App private key behind its resource
# policies. The secret policy and the KMS key policy limit reads to the github
# worker, but an account admin could rewrite either one and then read the key.
# This denies those rewrites to everyone except the scaffolder pipeline, which
# owns both resources, and the break-glass role.

locals {
  github_app_key_exempt_principal_arns = concat(
    local.scp_exempt_principal_arns,
    ["arn:aws:iam::*:role/github-actions-tf-scaffolder"],
  )
}

data "aws_iam_policy_document" "scp_github_app_key" {
  statement {
    sid    = "DenyChangingGitHubAppKeySecretPolicy"
    effect = "Deny"
    actions = [
      "secretsmanager:DeleteResourcePolicy",
      "secretsmanager:PutResourcePolicy",
    ]
    resources = ["arn:aws:secretsmanager:${local.allowed_region}:*:secret:${var.project}-scaffolder-github-app-key-*"]

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = local.github_app_key_exempt_principal_arns
    }
  }

  # The key has no fixed ARN, so it is matched on the tags the scaffolder stack
  # gives it. TagResource and UntagResource are denied as well, so the tags this
  # statement matches on cannot be changed to slip the key out of scope.
  statement {
    sid    = "DenyChangingGitHubAppKeyKmsKey"
    effect = "Deny"
    actions = [
      "kms:DisableKey",
      "kms:PutKeyPolicy",
      "kms:ScheduleKeyDeletion",
      "kms:TagResource",
      "kms:UntagResource",
    ]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = [var.project]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Service"
      values   = ["scaffolder"]
    }

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = local.github_app_key_exempt_principal_arns
    }
  }
}

resource "aws_organizations_policy" "scp_github_app_key" {
  name        = "idp-github-app-key"
  description = "Denies rewriting the resource policies that guard the scaffolder's GitHub App private key"
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.scp_github_app_key.minified_json

  tags = local.tags
}

resource "aws_organizations_policy_attachment" "scp_github_app_key" {
  count = contains(local.attached_scps, "github_app_key") ? 1 : 0

  policy_id = aws_organizations_policy.scp_github_app_key.id
  target_id = aws_organizations_organizational_unit.workloads.id
}
