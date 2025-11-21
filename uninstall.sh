#!/bin/bash
source config.env

echo "Finding EC2 Instances..."
INSTANCE_IDS=$(aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=$INSTANCE_NAME" \
  --query "Reservations[*].Instances[*].InstanceId" --output text)

if [ "$INSTANCE_IDS" != "" ]; then
  echo "Terminating EC2 Instances..."
  aws ec2 terminate-instances --instance-ids $INSTANCE_IDS
fi

echo "Deleting Security Group..."
aws ec2 delete-security-group --group-name $SECURITY_GROUP_NAME 2>/dev/null

echo "Deleting Key Pair..."
aws ec2 delete-key-pair --key-name $KEY_NAME
rm -f $KEY_NAME.pem

echo "Deleting S3 Buckets..."
BUCKETS=$(aws s3api list-buckets --query "Buckets[?starts_with(Name, '$BUCKET_NAME_PREFIX')].Name" --output text)
for B in $BUCKETS; do
  aws s3 rb s3://$B --force
done

echo "All resources deleted!"

