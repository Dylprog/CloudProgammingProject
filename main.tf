resource "random_id" "suffix" { //this helps add a random code to make the bucket name unique
  byte_length = 3
}

resource "aws_s3_bucket" "site_origin" { //local name, in the file
  bucket = "site-origin-dylanhaughney-${random_id.suffix.hex}" //unique name needed. name for AWS. ramdom-id is used here. 
  tags = {
    environment = "labs"
  }
}

resource "aws_s3_bucket_public_access_block" "site_origin" { //this allows who can view what
  bucket = aws_s3_bucket.site_origin.bucket

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "site_origin" { // Default so probably not required.
  bucket = aws_s3_bucket.site_origin.bucket
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "site_origin" { // Security feature. secures objects from deletion or similiar. 
  bucket = aws_s3_bucket.site_origin.bucket
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_object" "content" { //uploads html to our s3 bucket

    depends_on = [ aws_s3_bucket.site_origin ] //specifies dependencies

    bucket = aws_s3_bucket.site_origin.bucket
    key = "index.html" //name of resource
    source = "./index.html" //path to file. all in the same diretory so can use ./(filename)
    server_side_encryption = "AES256"
    content_type = "text/html" //if dont specfic this AWS will ask you to download the file rather than just seeing it as a visitor
}

resource "aws_s3_object" "css_content" { //uploads css to our s3 bucket
    depends_on = [ aws_s3_bucket.site_origin ]

    bucket = aws_s3_bucket.site_origin.bucket
    key = "styles.css"
    source = "./styles.css"
    server_side_encryption = "AES256"
    content_type = "text/css"
}

resource "aws_cloudfront_origin_access_control" "site_access" {
    name = "security_pillar100_cf_s3_oac"
    origin_access_control_origin_type = "s3"
    signing_behavior = "always" //generating signed URLs 
    signing_protocol = "sigv4" //rules and procedures for access of URLs
}

resource "aws_cloudfront_distribution" "site_access" {

    depends_on = [ aws_cloudfront_origin_access_control.site_access, aws_s3_bucket.site_origin ] //depends on the creation of these

    enabled = true
    default_root_object =  "index.html" //distrubition which to load first

    default_cache_behavior {
      allowed_methods = ["GET", "HEAD"]
      cached_methods = ["GET", "HEAD"]
      target_origin_id = aws_s3_bucket.site_origin.id
      viewer_protocol_policy = "https-only" //only to fetch the page
      //origin_access_control_id = aws_cloudfront_origin_access_control.site_access.id
      
      forwarded_values {
        query_string = false
        cookies {
          forward = "none"
        }
      }
    }
    
    origin { //where CloudFront fetchs static resources from
      domain_name = aws_s3_bucket.site_origin.bucket_domain_name
      origin_id = aws_s3_bucket.site_origin.id
      origin_access_control_id = aws_cloudfront_origin_access_control.site_access.id
    }


    restrictions {
      geo_restriction {
        restriction_type = "whitelist" //allows clients from the locations to visit. blacklist is the opposite it denies users
        locations = [
          # European countries
          "AT", "BE", "BG", "HR", "CY", "CZ", "DK", "EE", "FI", "FR", "DE", "GR", "HU", "IE", "IT", "LV", "LT", "LU", "MT", "NL", "PL", "PT", "RO", "SK", "SI", "ES", "SE",
          # UAE
          "AE",
          # North America
          "US", "CA"
        ]
      }
    }
    
    viewer_certificate {
        cloudfront_default_certificate = true 
    }  
}

resource "aws_s3_bucket_policy" "site_origin" {
    depends_on = [ aws_cloudfront_distribution.site_access, aws_s3_bucket.site_origin ]

    bucket = aws_s3_bucket.site_origin.id
    policy = data.aws_iam_policy_document.site_origin.json
  
}


data "aws_iam_policy_document" "site_origin" {
    depends_on = [ aws_cloudfront_distribution.site_access, aws_s3_bucket.site_origin ]

    statement {
      sid = "s3_cloudfront_static_website" //optional. defines statement ID
      effect = "Allow"
      actions = ["s3:GetObject"] //allows cloudfront to obtain objects from s3. its actions performed

      principals { 
       identifiers = ["cloudfront.amazonaws.com"] 
       type = "Service"
      }

      resources = [
        "arn:aws:s3:::${aws_s3_bucket.site_origin.bucket}/*" //all of s3 buckets content that the statement will apply to 
      ]

      condition {
        test = "StringEquals"
        variable = "AWS:SourceArn"

        values = [aws_cloudfront_distribution.site_access.arn]
    }
}
}