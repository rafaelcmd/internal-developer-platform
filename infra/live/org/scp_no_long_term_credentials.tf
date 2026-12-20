# SCP that stops any principal in a Workloads account from creating IAM users,
# access keys or console passwords. People sign in through Identity Center and
# pipelines through GitHub OIDC, so nothing in the platform needs a long-term
# credential. Keys that already exist keep working; this blocks only new ones.

data "aws_iam_policy_document" "scp_no_long_term_credentials" {
  statement {
    sid    = "DenyLongTermCredentials"
    effect = "Deny"
    actions = [
      "iam:CreateAccessKey",
      "iam:CreateLoginProfile",
      "iam:CreateUser",
      "iam:UpdateLoginProfile",
    ]
    resources = ["*"]

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = local.scp_exempt_principal_arns
    }
  }
}

resource "aws_organizations_policy" "scp_no_long_term_credentials" {
  name        = "idp-no-long-term-credentials"
  description = "Denies creating IAM users, access keys and console passwords"
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.scp_no_long_term_credentials.minified_json

  tags = local.tags
}

resource "aws_organizations_policy_attachment" "scp_no_long_term_credentials" {
  count = contains(local.attached_scps, "no_long_term_credentials") ? 1 : 0

  policy_id = aws_organizations_policy.scp_no_long_term_credentials.id
  target_id = aws_organizations_organizational_unit.workloads.id
}
