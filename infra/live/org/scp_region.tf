# SCP that denies every API call outside the platform's Region, so a leaked
# credential cannot run resources where nobody looks and nothing is budgeted.
# Global services are exempt through NotAction. It touches every call, so it is
# attached after the baseline and credential SCPs have passed their gates.

data "aws_iam_policy_document" "scp_region" {
  # Global services send their requests to us-east-1 already, so this list is a
  # safety margin should the allowed Region ever change.
  statement {
    sid    = "DenyOutsideAllowedRegion"
    effect = "Deny"
    not_actions = [
      "account:*",
      "aws-portal:*",
      "budgets:*",
      "ce:*",
      "cloudfront:*",
      "globalaccelerator:*",
      "health:*",
      "iam:*",
      "identitystore:*",
      "organizations:*",
      "pricing:*",
      "route53:*",
      "route53domains:*",
      "sso:*",
      "sts:*",
      "support:*",
      "trustedadvisor:*",
      "waf:*",
    ]
    resources = ["*"]

    condition {
      test     = "StringNotEquals"
      variable = "aws:RequestedRegion"
      values   = [local.allowed_region]
    }

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = local.scp_exempt_principal_arns
    }
  }
}

resource "aws_organizations_policy" "scp_region" {
  name        = "idp-region-${local.allowed_region}"
  description = "Denies every non-global API call outside ${local.allowed_region}"
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.scp_region.minified_json

  tags = local.tags
}

resource "aws_organizations_policy_attachment" "scp_region" {
  count = contains(local.attached_scps, "region") ? 1 : 0

  policy_id = aws_organizations_policy.scp_region.id
  target_id = aws_organizations_organizational_unit.workloads.id
}
