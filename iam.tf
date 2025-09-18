# IAM Policy for CloudFront and S3 access
resource "aws_iam_policy" "terraform_cloudfront_policy" {
  name        = "terraform-cloudfront-policy"
  description = "Policy for Terraform user to manage CloudFront and S3 resources"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "cloudfront:CreateOriginAccessControl",
          "cloudfront:GetOriginAccessControl", 
          "cloudfront:UpdateOriginAccessControl",
          "cloudfront:DeleteOriginAccessControl",
          "cloudfront:CreateDistribution",
          "cloudfront:GetDistribution",
          "cloudfront:UpdateDistribution", 
          "cloudfront:DeleteDistribution",
          "cloudfront:TagResource",
          "cloudfront:UntagResource",
          "cloudfront:ListTagsForResource"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:*"
        ]
        Resource = "*"
      }
    ]
  })
}

# Attach the policy to your terraform-user
resource "aws_iam_user_policy_attachment" "terraform_cloudfront_attachment" {
  user       = "terraform-user"
  policy_arn = aws_iam_policy.terraform_cloudfront_policy.arn
}
