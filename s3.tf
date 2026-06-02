# --- CloudFront Origin Access Control ---
resource "aws_cloudfront_origin_access_control" "s3" {
  name                              = "${var.project_name}-s3-oac"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# --- S3 Bucket Policy: Allow CloudFront OAC to read admin/ and frontend/ ---
data "aws_caller_identity" "current" {}

resource "aws_s3_bucket_policy" "ui_access" {
  bucket = data.aws_s3_bucket.media.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudFrontOAC"
        Effect    = "Allow"
        Principal = { Service = "cloudfront.amazonaws.com" }
        Action    = "s3:GetObject"
        Resource = [
          "${data.aws_s3_bucket.media.arn}/admin/*",
          "${data.aws_s3_bucket.media.arn}/frontend/*"
        ]
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = [
              aws_cloudfront_distribution.admin.arn,
              aws_cloudfront_distribution.frontend.arn
            ]
          }
        }
      }
    ]
  })
}
