resource "aws_s3_bucket" "messages" {
  bucket_prefix = var.bucket_prefix
}

resource "aws_iam_role" "firehose" {
  name = "iot_firehose_s3_delivery_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "firehose.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "firehose_s3" {
  name = "firehose-s3-delivery-policy"
  role = aws_iam_role.firehose.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "s3:AbortMultipartUpload",
        "s3:GetBucketLocation",
        "s3:GetObject",
        "s3:ListBucket",
        "s3:ListBucketMultipartUploads",
        "s3:PutObject"
      ]
      Resource = [
        aws_s3_bucket.messages.arn,
        "${aws_s3_bucket.messages.arn}/*"
      ]
    }]
  })
}

resource "aws_kinesis_firehose_delivery_stream" "alltopics_stream" {
  name        = "mqtt-kinesis-firehose-stream-s3"
  destination = "extended_s3"

  extended_s3_configuration {
    role_arn   = aws_iam_role.firehose.arn
    bucket_arn = aws_s3_bucket.messages.arn
  }

  # The role needs its S3 permissions before Firehose can use it
  depends_on = [aws_iam_role_policy.firehose_s3]
}
