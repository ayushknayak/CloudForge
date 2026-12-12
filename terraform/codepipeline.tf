
# -------------------------------------------
# 1. GitHub Connection
# -------------------------------------------

locals {
  github_connection_arn = "arn:aws:codeconnections:ap-south-1:276947488518:connection/13df990b-9987-45e0-bc5a-b2586dda0376"
}

# -------------------------------------------
# 2. CodePipeline IAM Trust Policy
# -------------------------------------------

data "aws_iam_policy_document" "pipeline_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["codepipeline.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "pipeline" {
  name               = "cloudforge-codepipeline-role"
  assume_role_policy = data.aws_iam_policy_document.pipeline_trust.json

  tags = {
    Environment = "shared"
  }
}

# -------------------------------------------
# 3. CodePipeline IAM Permissions
# -------------------------------------------

data "aws_iam_policy_document" "pipeline_permissions" {

  # Artifact bucket metadata
  statement {
    sid    = "ArtifactBucketAccess"
    effect = "Allow"

    actions = [
      "s3:GetBucketLocation",
      "s3:ListBucket",
      "s3:GetBucketVersioning"
    ]

    resources = [
      aws_s3_bucket.pipeline_artifacts.arn
    ]
  }

  # Read/write pipeline artifacts
  statement {
    sid    = "ArtifactObjectAccess"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:GetObjectVersion",
      "s3:PutObject"
    ]

    resources = [
      "${aws_s3_bucket.pipeline_artifacts.arn}/*"
    ]
  }

  # GitHub CodeConnections permission
  statement {
    sid    = "GitHubConnection"
    effect = "Allow"

    actions = [
      "codeconnections:UseConnection"
    ]

    resources = [
      local.github_connection_arn
    ]
  }

  # Start and monitor CodeBuild
  statement {
    sid    = "RunCodeBuild"
    effect = "Allow"

    actions = [
      "codebuild:StartBuild",
      "codebuild:BatchGetBuilds"
    ]

    resources = [
      aws_codebuild_project.cloudforge_build.arn
    ]
  }

  # -------------------------------------------
  # Staging S3 Deployment Permissions
  # -------------------------------------------

  statement {
    sid    = "StagingBucketAccess"
    effect = "Allow"

    actions = [
      "s3:GetBucketLocation",
      "s3:GetBucketVersioning",
      "s3:GetBucketAcl"
    ]

    resources = [
      aws_s3_bucket.website["staging"].arn
    ]
  }

  statement {
    sid    = "StagingObjectAccess"
    effect = "Allow"

    actions = [
      "s3:PutObject"
    ]

    resources = [
      "${aws_s3_bucket.website["staging"].arn}/*"
    ]
  }

  # -------------------------------------------
  # Production S3 Deployment Permissions
  # -------------------------------------------

  statement {
    sid    = "ProductionBucketAccess"
    effect = "Allow"

    actions = [
      "s3:GetBucketLocation",
      "s3:GetBucketVersioning",
      "s3:GetBucketAcl"
    ]

    resources = [
      aws_s3_bucket.website["production"].arn
    ]
  }

  statement {
    sid    = "ProductionObjectAccess"
    effect = "Allow"

    actions = [
      "s3:PutObject"
    ]

    resources = [
      "${aws_s3_bucket.website["production"].arn}/*"
    ]
  }

  # -------------------------------------------
  # AWS Lambda Invocation Permissions
  # -------------------------------------------

  statement {
    sid    = "InvokeAmplifyLambda"
    effect = "Allow"

    actions = [
      "lambda:InvokeFunction"
    ]

    resources = [
      aws_lambda_function.deploy_amplify.arn
    ]
  }
}

resource "aws_iam_role_policy" "pipeline" {
  name   = "cloudforge-codepipeline-policy"
  role   = aws_iam_role.pipeline.id
  policy = data.aws_iam_policy_document.pipeline_permissions.json
}

# -------------------------------------------
# 4. AWS CodePipeline
# -------------------------------------------

resource "aws_codepipeline" "cloudforge" {
  name          = "cloudforge-pipeline"
  role_arn      = aws_iam_role.pipeline.arn
  pipeline_type = "V1"

  artifact_store {
    location = aws_s3_bucket.pipeline_artifacts.bucket
    type     = "S3"
  }

  # -------------------------------------------
  # Stage 1: GitHub Source
  # -------------------------------------------

  stage {
    name = "Source"

    action {
      name             = "GitHubSource"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeStarSourceConnection"
      version          = "1"
      output_artifacts = ["SourceArtifact"]

      configuration = {
        ConnectionArn        = local.github_connection_arn
        FullRepositoryId     = "ayushknayak/CloudForge"
        BranchName           = "main"
        OutputArtifactFormat = "CODE_ZIP"
        DetectChanges        = "true"
      }
    }
  }

  # -------------------------------------------
  # Stage 2: CodeBuild
  # -------------------------------------------

  stage {
    name = "Build"

    action {
      name             = "BuildReactApp"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      input_artifacts  = ["SourceArtifact"]
      output_artifacts = ["BuildArtifact"]

      configuration = {
        ProjectName = aws_codebuild_project.cloudforge_build.name
      }
    }
  }

  # -------------------------------------------
  # Stage 3: Deploy to Staging
  # -------------------------------------------

  stage {
    name = "DeployStaging"

    action {
      name            = "DeployToStaging"
      category        = "Deploy"
      owner           = "AWS"
      provider        = "S3"
      version         = "1"
      input_artifacts = ["BuildArtifact"]

      configuration = {
        BucketName = aws_s3_bucket.website["staging"].bucket
        Extract    = "true"
      }
    }
  }

  # -------------------------------------------
  # Stage 4: Manual Approval
  # -------------------------------------------

  stage {
    name = "ManualApproval"

    action {
      name     = "ApproveProduction"
      category = "Approval"
      owner    = "AWS"
      provider = "Manual"
      version  = "1"

      configuration = {
        CustomData = "Verify the staging build before approving production deployment."
      }
    }
  }

  # -------------------------------------------
  # Stage 5: Deploy to Production
  # -------------------------------------------

  stage {
    name = "DeployProduction"

    action {
      name            = "DeployToProduction"
      category        = "Deploy"
      owner           = "AWS"
      provider        = "S3"
      version         = "1"
      input_artifacts = ["BuildArtifact"]

      configuration = {
        BucketName = aws_s3_bucket.website["production"].bucket
        Extract    = "true"
      }
    }
  }

  # -------------------------------------------
  # Stage 6: Deploy to AWS Amplify
  # -------------------------------------------

  stage {
    name = "DeployAmplify"

    action {
      name            = "PublishLiveWebsite"
      category        = "Invoke"
      owner           = "AWS"
      provider        = "Lambda"
      version         = "1"
      input_artifacts = ["BuildArtifact"]

      configuration = {
        FunctionName = aws_lambda_function.deploy_amplify.function_name
      }
    }
  }

  # -------------------------------------------
  # Dependencies
  # -------------------------------------------

  depends_on = [
    aws_iam_role_policy.pipeline,
    aws_iam_role_policy.codebuild_artifacts,
    aws_iam_role_policy.amplify_lambda
  ]

  tags = {
    Environment = "shared"
    Purpose     = "React CI/CD pipeline"
  }
}
