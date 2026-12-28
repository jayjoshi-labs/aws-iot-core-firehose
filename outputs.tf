output "bucket_name" {
  description = "S3 bucket that receives the MQTT messages"
  value       = aws_s3_bucket.messages.bucket
}

output "delivery_stream_name" {
  description = "Kinesis Data Firehose delivery stream fed by the IoT topic rule"
  value       = aws_kinesis_firehose_delivery_stream.alltopics_stream.name
}
