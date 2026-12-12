
data "aws_caller_identity" "current" {}

locals {
  environments = toset(["staging", "production"])
}

resource "aws_s3_bucket" "website" {
  for_each = local.environments

  bucket = "${var.project_name}-${each.key}-${data.aws_caller_identity.current.account_id}-${var.aws_region}"

  tags = {
    Environment = each.key
    Purpose     = "Static website hosting"
  }
}

resource "aws_s3_bucket_public_access_block" "website" {
  for_each = aws_s3_bucket.website

  bucket = each.value.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "website" {
  for_each = aws_s3_bucket.website

  bucket = each.value.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "website" {
  for_each = aws_s3_bucket.website

  bucket = each.value.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

output "website_bucket_names" {
  value = {
    for environment, bucket in aws_s3_bucket.website :
    environment => bucket.id
  }
}
