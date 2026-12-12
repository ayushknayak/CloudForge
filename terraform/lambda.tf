
# -------------------------------------------
# 1. Lambda IAM Trust Policy
# -------------------------------------------

data "aws_iam_policy_document" "lambda_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

# -------------------------------------------
# 2. Lambda IAM Role
# -------------------------------------------

resource "aws_iam_role" "amplify_lambda" {
  name               = "cloudforge-amplify-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_trust.json

  tags = {
    Environment = "shared"
    Purpose     = "Amplify deployment automation"
  }
}

# -------------------------------------------
# 3. Lambda CloudWatch Logs
# -------------------------------------------

resource "aws_cloudwatch_log_group" "amplify_lambda" {
  name              = "/aws/lambda/cloudforge-deploy-amplify"
  retention_in_days = 3
}

# -------------------------------------------
# 4. Lambda IAM Permissions
# -------------------------------------------

data "aws_iam_policy_document" "amplify_lambda_permissions" {

  # Read approved CodePipeline build artifact
  statement {
    sid    = "ReadPipelineArtifacts"
    effect = "Allow"

    actions = [
      "s3:GetObject"
    ]

    resources = [
      "${aws_s3_bucket.pipeline_artifacts.arn}/*"
    ]
  }

  # -------------------------------------------
  # Create and Start Amplify Deployments
  # FIX: Include deployment resource ARN
  # -------------------------------------------

  statement {
    sid    = "ManageAmplifyDeployment"
    effect = "Allow"

    actions = [
      "amplify:CreateDeployment",
      "amplify:StartDeployment"
    ]

    resources = [
      "arn:aws:amplify:${var.aws_region}:${data.aws_caller_identity.current.account_id}:apps/d2xu1p5xgrq5nk/branches/main",
      "arn:aws:amplify:${var.aws_region}:${data.aws_caller_identity.current.account_id}:apps/d2xu1p5xgrq5nk/branches/main/deployments/*"
    ]
  }

  # -------------------------------------------
  # Check Amplify Deployment Status
  # -------------------------------------------

  statement {
    sid    = "CheckAmplifyDeployment"
    effect = "Allow"

    actions = [
      "amplify:GetJob"
    ]

    resources = [
      "arn:aws:amplify:${var.aws_region}:${data.aws_caller_identity.current.account_id}:apps/d2xu1p5xgrq5nk/branches/main/jobs/*"
    ]
  }

  # -------------------------------------------
  # Report Result to CodePipeline
  # -------------------------------------------

  statement {
    sid    = "ReportPipelineStatus"
    effect = "Allow"

    actions = [
      "codepipeline:PutJobSuccessResult",
      "codepipeline:PutJobFailureResult"
    ]

    resources = ["*"]
  }

  # -------------------------------------------
  # Write CloudWatch Logs
  # -------------------------------------------

  statement {
    sid    = "WriteLambdaLogs"
    effect = "Allow"

    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]

    resources = [
      "${aws_cloudwatch_log_group.amplify_lambda.arn}:*"
    ]
  }
}

# -------------------------------------------
# 5. Attach IAM Policy to Lambda Role
# -------------------------------------------

resource "aws_iam_role_policy" "amplify_lambda" {
  name   = "cloudforge-amplify-lambda-policy"
  role   = aws_iam_role.amplify_lambda.id
  policy = data.aws_iam_policy_document.amplify_lambda_permissions.json
}

# -------------------------------------------
# 6. AWS Lambda Function
# -------------------------------------------

resource "aws_lambda_function" "deploy_amplify" {
  function_name = "cloudforge-deploy-amplify"
  description   = "Deploy approved CloudForge build to Amplify Hosting"

  role    = aws_iam_role.amplify_lambda.arn
  runtime = "python3.12"
  handler = "deploy_amplify.lambda_handler"

  filename         = "${path.module}/deploy_amplify.zip"
  source_code_hash = filebase64sha256("${path.module}/deploy_amplify.zip")

  timeout     = 240
  memory_size = 256

  environment {
    variables = {
      AMPLIFY_APP_ID = "d2xu1p5xgrq5nk"
      AMPLIFY_BRANCH = "main"
    }
  }

  depends_on = [
    aws_iam_role_policy.amplify_lambda,
    aws_cloudwatch_log_group.amplify_lambda
  ]

  tags = {
    Environment = "production"
    Purpose     = "Amplify CI/CD deployment"
  }
}
