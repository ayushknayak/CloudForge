
# -------------------------------------------
# CodePipeline Artifact Bucket
# -------------------------------------------

resource "aws_s3_bucket" "pipeline_artifacts" {
  bucket = "cloudforge-pipeline-artifacts-${data.aws_caller_identity.current.account_id}-${var.aws_region}"

  tags = {
    Environment = "shared"
    Purpose     = "CodePipeline artifact storage"
  }
}

# Keep artifacts private
resource "aws_s3_bucket_public_access_block" "pipeline_artifacts" {
  bucket = aws_s3_bucket.pipeline_artifacts.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Enable encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "pipeline_artifacts" {
  bucket = aws_s3_bucket.pipeline_artifacts.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Enable versioning
resource "aws_s3_bucket_versioning" "pipeline_artifacts" {
  bucket = aws_s3_bucket.pipeline_artifacts.id

  versioning_configuration {
    status = "Enabled"
  }
}

# -------------------------------------------
# CodeBuild: S3 Artifact Permissions
# -------------------------------------------

data "aws_iam_policy_document" "codebuild_artifacts" {
  statement {
    sid    = "ListArtifactBucket"
    effect = "Allow"

    actions = [
      "s3:ListBucket",
      "s3:GetBucketLocation"
    ]

    resources = [
      aws_s3_bucket.pipeline_artifacts.arn
    ]
  }

  statement {
    sid    = "ReadWriteBuildArtifacts"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject"
    ]

    resources = [
      "${aws_s3_bucket.pipeline_artifacts.arn}/*"
    ]
  }
}

resource "aws_iam_role_policy" "codebuild_artifacts" {
  name   = "cloudforge-codebuild-artifacts"
  role   = aws_iam_role.codebuild.id
  policy = data.aws_iam_policy_document.codebuild_artifacts.json
}
