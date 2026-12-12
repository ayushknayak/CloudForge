
# -------------------------------------------
# 1. IAM Role - CodeBuild Permissions
# -------------------------------------------

data "aws_iam_policy_document" "codebuild_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["codebuild.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "codebuild" {
  name               = "cloudforge-codebuild-role"
  assume_role_policy = data.aws_iam_policy_document.codebuild_trust.json

  tags = {
    Environment = "shared"
  }
}

# -------------------------------------------
# 2. CloudWatch Log Group
# -------------------------------------------

resource "aws_cloudwatch_log_group" "codebuild" {
  name              = "/aws/codebuild/cloudforge-build"
  retention_in_days = 3

  tags = {
    Purpose = "CodeBuild logs"
  }
}

# -------------------------------------------
# 3. IAM Policy - CloudWatch Logging
# -------------------------------------------

data "aws_iam_policy_document" "codebuild_logs" {
  statement {
    effect = "Allow"

    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]

    resources = [
      "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/codebuild/cloudforge-build:*"
    ]
  }
}

resource "aws_iam_role_policy" "codebuild_logs" {
  name   = "cloudforge-codebuild-logs"
  role   = aws_iam_role.codebuild.id
  policy = data.aws_iam_policy_document.codebuild_logs.json
}

# -------------------------------------------
# 4. CodeBuild Project for CodePipeline
# -------------------------------------------

resource "aws_codebuild_project" "cloudforge_build" {
  name          = "cloudforge-build"
  description   = "CloudForge React website CI/CD build"
  service_role  = aws_iam_role.codebuild.arn
  build_timeout = 15

  # CodePipeline receives the compiled build artifact
  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false
  }

  # CodePipeline supplies the source from GitHub
  source {
    type      = "CODEPIPELINE"
    buildspec = "buildspec.yml"
  }

  logs_config {
    cloudwatch_logs {
      group_name = aws_cloudwatch_log_group.codebuild.name
      status     = "ENABLED"
    }
  }

  depends_on = [
    aws_iam_role_policy.codebuild_logs
  ]

  tags = {
    Environment = "shared"
    Purpose     = "React CI/CD build"
  }
}
