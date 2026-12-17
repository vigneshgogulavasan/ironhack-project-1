provider "aws" {
  region = "us-east-1"
}

data "aws_caller_identity" "current" {}

locals {
  caller_name = lower(
    element(
      split("/", data.aws_caller_identity.current.arn),
      length(split("/", data.aws_caller_identity.current.arn)) - 1
    )
  )

  final_bucket_name = "votingapp-tfstate-${local.caller_name}-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket" "votingapp_state" {
  bucket = local.final_bucket_name
}

resource "aws_s3_bucket_versioning" "votingapp_state_version" {
  bucket = aws_s3_bucket.votingapp_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "votingapp_state_sse" {
  bucket = aws_s3_bucket.votingapp_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "votingapp_state_pa" {
  bucket = aws_s3_bucket.votingapp_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
