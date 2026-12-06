# The break-glass role in the workload account: the way in when an SCP blocks
# everything else, so SCPs attached to the Workloads OU exempt it by name. Only
# the management account's OrgAdmin permission set can assume it. It is also how
# the workload provider reaches 413703165862. Created by hand, so that it exists
# before any SCP does, and imported here.

import {
  to = aws_iam_role.break_glass
  id = local.break_glass_role_name
}

import {
  to = aws_iam_role_policy_attachment.break_glass_admin
  id = "${local.break_glass_role_name}/arn:aws:iam::aws:policy/AdministratorAccess"
}

# Identity Center sessions do not carry aws:MultiFactorAuthPresent, so MFA is
# enforced at the Identity Center sign-in rather than here. The leading * in the
# pattern covers role paths with and without a Region segment.
data "aws_iam_policy_document" "break_glass_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.management_account_id}:root"]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:PrincipalArn"
      values   = ["arn:aws:iam::${local.management_account_id}:role/aws-reserved/sso.amazonaws.com/*AWSReservedSSO_OrgAdmin_*"]
    }
  }
}

# The path stays "/": the SCP exemption matches role/OrganizationAccountAccessRole,
# and a role outside /idp/workload/ is out of reach of every workload pipeline.
resource "aws_iam_role" "break_glass" {
  provider = aws.workload

  name                 = local.break_glass_role_name
  assume_role_policy   = data.aws_iam_policy_document.break_glass_trust.json
  max_session_duration = 3600

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy_attachment" "break_glass_admin" {
  provider = aws.workload

  role       = aws_iam_role.break_glass.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}
