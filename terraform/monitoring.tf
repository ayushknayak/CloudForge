
# -------------------------------------------
# CloudForge Monitoring & Failure Alerts
# -------------------------------------------

variable "alert_email" {
  description = "Email for CloudForge pipeline failure alerts"
  type        = string
}

# -------------------------------------------
# 1. SNS Notification Topic
# -------------------------------------------

resource "aws_sns_topic" "pipeline_alerts" {
  name = "cloudforge-pipeline-alerts"

  tags = {
    Project = "CloudForge"
    Purpose = "Pipeline failure notifications"
  }
}

# -------------------------------------------
# 2. SNS Topic Permissions
# -------------------------------------------

data "aws_iam_policy_document" "pipeline_sns_policy" {

  # Allow AWS account to manage the SNS topic
  statement {
    sid    = "AllowAccountManagement"
    effect = "Allow"

    actions = [
      "sns:GetTopicAttributes",
      "sns:SetTopicAttributes",
      "sns:AddPermission",
      "sns:RemovePermission",
      "sns:DeleteTopic",
      "sns:Subscribe",
      "sns:ListSubscriptionsByTopic",
      "sns:Publish"
    ]

    principals {
      type = "AWS"

      identifiers = [
        "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
      ]
    }

    resources = [
      aws_sns_topic.pipeline_alerts.arn
    ]
  }

  # Allow EventBridge to publish notifications
  statement {
    sid    = "AllowEventBridgePublish"
    effect = "Allow"

    actions = [
      "sns:Publish"
    ]

    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }

    resources = [
      aws_sns_topic.pipeline_alerts.arn
    ]
  }
}

# -------------------------------------------
# 3. Attach SNS Topic Policy
# -------------------------------------------

resource "aws_sns_topic_policy" "pipeline_alerts" {
  arn    = aws_sns_topic.pipeline_alerts.arn
  policy = data.aws_iam_policy_document.pipeline_sns_policy.json
}

# -------------------------------------------
# 4. Email Subscription
# -------------------------------------------

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.pipeline_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# -------------------------------------------
# 5. EventBridge Rule: Pipeline FAILED
# -------------------------------------------

resource "aws_cloudwatch_event_rule" "pipeline_failed" {
  name        = "cloudforge-pipeline-failed"
  description = "Detect failed CloudForge pipeline executions"

  event_pattern = jsonencode({
    source = ["aws.codepipeline"]

    "detail-type" = [
      "CodePipeline Pipeline Execution State Change"
    ]

    detail = {
      pipeline = ["cloudforge-pipeline"]
      state    = ["FAILED"]
    }
  })

  tags = {
    Project = "CloudForge"
    Purpose = "Pipeline failure detection"
  }
}

# -------------------------------------------
# 6. EventBridge Target: SNS
# -------------------------------------------

resource "aws_cloudwatch_event_target" "pipeline_alerts" {
  rule      = aws_cloudwatch_event_rule.pipeline_failed.name
  target_id = "CloudForgeSNSAlerts"
  arn       = aws_sns_topic.pipeline_alerts.arn

  depends_on = [
    aws_sns_topic_policy.pipeline_alerts
  ]
}
