
# ---------------------------------------------------
# 1. CloudFront Origin Access Control
# ---------------------------------------------------

resource "aws_cloudfront_origin_access_control" "website" {
  for_each = aws_s3_bucket.website

  name = "cloudforge-${each.key}-oac"

  description                       = "Secure access for ${each.key} website"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# ---------------------------------------------------
# 2. CloudFront distributions
# ---------------------------------------------------

resource "aws_cloudfront_distribution" "website" {
  for_each = aws_s3_bucket.website

  enabled             = true
  is_ipv6_enabled     = true
  comment             = "CloudForge ${each.key} website"
  default_root_object = "index.html"

  origin {
    domain_name = each.value.bucket_regional_domain_name
    origin_id   = "S3-${each.key}"

    origin_access_control_id = aws_cloudfront_origin_access_control.website[each.key].id

    s3_origin_config {
      origin_access_identity = ""
    }
  }

  default_cache_behavior {
    target_origin_id       = "S3-${each.key}"
    viewer_protocol_policy = "redirect-to-https"

    allowed_methods = ["GET", "HEAD"]
    cached_methods  = ["GET", "HEAD"]

    forwarded_values {
      query_string = false

      cookies {
        forward = "none"
      }
    }

    min_ttl     = 0
    default_ttl = 300
    max_ttl     = 3600

    compress = true
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  price_class = "PriceClass_100"

  tags = {
    Name        = "CloudForge-${each.key}"
    Environment = each.key
  }
}

# ---------------------------------------------------
# 3. Permissions: CloudFront can read private S3
# ---------------------------------------------------

data "aws_iam_policy_document" "cloudfront_s3" {
  for_each = aws_s3_bucket.website

  statement {
    sid    = "AllowCloudFrontRead"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    actions = ["s3:GetObject"]

    resources = [
      "${each.value.arn}/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"

      values = [
        aws_cloudfront_distribution.website[each.key].arn
      ]
    }
  }
}

resource "aws_s3_bucket_policy" "cloudfront" {
  for_each = aws_s3_bucket.website

  bucket = each.value.id
  policy = data.aws_iam_policy_document.cloudfront_s3[each.key].json

  depends_on = [
    aws_s3_bucket_public_access_block.website
  ]
}

# ---------------------------------------------------
# 4. Outputs - Website URLs
# ---------------------------------------------------

output "website_urls" {
  description = "CloudFront HTTPS URLs"

  value = {
    for environment, distribution in aws_cloudfront_distribution.website :
    environment => "https://${distribution.domain_name}"
  }
}

output "cloudfront_distribution_ids" {
  value = {
    for environment, distribution in aws_cloudfront_distribution.website :
    environment => distribution.id
  }
}
