# AWS IoT Core Firehose

Terraform configuration for routing AWS IoT Core MQTT messages to Amazon Kinesis Data Firehose for storage in Amazon S3.

## Overview

This repository contains Terraform code to:
- Create an AWS IoT Topic Rule that captures MQTT messages on all non-reserved topics
- Create the Kinesis Data Firehose delivery stream and its S3 bucket
- Configure IAM roles that let IoT write to Firehose and Firehose write to S3

## Architecture

The solution implements the following data flow:

```mermaid
graph LR
    A["📡 AWS IoT Core<br/>(MQTT)"] -->|MQTT Messages| B["⚙️ Topic Rule<br/>(iot_kinesis_s3_alltopics)"]
    B -->|SELECT * FROM '#'| C["🔥 Kinesis Data<br/>Firehose<br/>(Delivery Stream)"]
    C -->|Batched records| D["💾 Amazon S3<br/>(Data Lake)"]

    E["🔐 IAM Role<br/>(iot_topic_firehose_analytics_role)"]
    B -->|Assumes| E
    E -->|Allows PutRecord| C
    C -->|Assumes| F["🔐 IAM Role<br/>(iot_firehose_s3_delivery_role)"]
    F -->|Allows writes| D

    style A fill:#FF9900,stroke:#232F3E,stroke-width:2px,color:#fff
    style B fill:#FF9900,stroke:#232F3E,stroke-width:2px,color:#fff
    style C fill:#FF9900,stroke:#232F3E,stroke-width:2px,color:#fff
    style D fill:#FF9900,stroke:#232F3E,stroke-width:2px,color:#fff
    style E fill:#146EB4,stroke:#232F3E,stroke-width:2px,color:#fff
    style F fill:#146EB4,stroke:#232F3E,stroke-width:2px,color:#fff
```

## Prerequisites

- Terraform >= 1.0
- AWS CLI configured with appropriate credentials
- Appropriate IAM permissions to create IoT rules, IAM roles, Firehose delivery streams and S3 buckets

## Resources

### `aws_iot_topic_rule.rule`
Routes MQTT messages to Kinesis Firehose with newline separators.
- **Name**: `iot_kinesis_s3_alltopics`
- **SQL Filter**: `SELECT * FROM '#'`
- **Output**: Kinesis Firehose stream with newline-delimited records

### `aws_iam_role.iot`
Service role for AWS IoT to assume, allowing it to access Firehose.
- **Name**: `iot_topic_firehose_analytics_role`
- **Trust Policy**: Allows `iot.amazonaws.com` service to assume the role

### `aws_iam_role_policy.iot_firehose`
Inline policy granting specific Firehose permissions (least-privilege):
- `firehose:PutRecord` - Write individual records
- `firehose:PutRecordBatch` - Write batch records
- Limited to the specific Firehose delivery stream ARN

### `aws_kinesis_firehose_delivery_stream.alltopics_stream`
Buffers records and writes them to S3.
- **Name**: `mqtt-kinesis-firehose-stream-s3`

### `aws_s3_bucket.messages`
Stores the delivered messages. The name starts with `bucket_prefix` and is shown in the `bucket_name` output.

### `aws_iam_role.firehose`
Lets Firehose write to that bucket only.

## Configuration

| Variable | Default | Description |
|---|---|---|
| `aws_region` | `us-east-1` | Region to deploy into |
| `bucket_prefix` | `iot-mqtt-messages-` | Start of the S3 bucket name |

If a delivery stream named `mqtt-kinesis-firehose-stream-s3` already exists in that region, `terraform apply` will fail. Import it first (and review the plan), or change the stream name in `firehose.tf`.

## Deployment

1. Initialize Terraform:
```bash
terraform init
```

2. Review the plan:
```bash
terraform plan
```

3. Apply the configuration:
```bash
terraform apply
```

## Usage

Once deployed:
1. MQTT messages published to any non-reserved topic are captured by the topic rule (topics starting with `$` are not)
2. Messages are sent to the Kinesis Firehose stream with newline separators
3. Firehose batches records before writing them to S3 (compression is not enabled)

## Security Considerations

- The IAM policy uses least-privilege access (specific Firehose actions only)
- The SQL filter `#` captures every non-reserved topic, so all of that traffic is stored and billed
- Consider modifying the SQL filter to capture only specific topics in production
- Each role is scoped to its one target: the delivery stream or the bucket

## Customization

### Change the MQTT Topic Filter
Edit the `sql` parameter in `aws_iot_topic_rule.rule` to capture specific topics:
```hcl
# Capture only temperature sensor topics
sql = "SELECT * FROM 'sensors/temperature/+'"
```

### Change the Record Separator
The `separator` parameter is added after each record. The default newline gives one JSON message per line when devices publish single-line JSON.

## Troubleshooting

- **Topic Rule Not Working**: Verify the message topic matches the SQL filter and the IoT role has permissions
- **Data Not Appearing in S3**: Check Firehose delivery stream configuration and buffer settings
- **Terraform Errors**: Ensure AWS credentials have permissions to create IoT and IAM resources

## References

- [AWS IoT Topic Rules Documentation](https://docs.aws.amazon.com/iot/latest/developerguide/iot-rules.html)
- [Kinesis Data Firehose Documentation](https://docs.aws.amazon.com/kinesis/latest/dev/what-is-this-service.html)
- [Terraform AWS IoT Topic Rule](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iot_topic_rule)
- [Terraform AWS IAM Role](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role)

## License

This project is provided as-is for reference and educational purposes.
