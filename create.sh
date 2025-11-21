#!/bin/bash
source config.env

echo "Checking AWS CLI..."
aws --version || exit 1

echo "Checking AWS credentials..."
aws sts get-caller-identity > /dev/null 2>&1 || { echo "Invalid credentials"; exit 1; }

echo "Creating Key Pair..."
aws ec2 create-key-pair --key-name $KEY_NAME --query "KeyMaterial" --output text > $KEY_NAME.pem 2>/dev/null
chmod 400 $KEY_NAME.pem

echo "Creating Security Group..."
SG_ID=$(aws ec2 describe-security-groups --group-names $SECURITY_GROUP_NAME --query "SecurityGroups[0].GroupId" --output text 2>/dev/null)
if [ "$SG_ID" == "None" ]; then
  SG_ID=$(aws ec2 create-security-group --group-name $SECURITY_GROUP_NAME --description "Demo SG" --query "GroupId" --output text)
  aws ec2 authorize-security-group-ingress --group-id $SG_ID --protocol tcp --port 22 --cidr 0.0.0.0/0
fi

echo "Launching EC2 Instance..."
INSTANCE_ID=$(aws ec2 run-instances \
  --image-id $AMI_ID \
  --instance-type $INSTANCE_TYPE \
  --count 1 \
  --key-name $KEY_NAME \
  --security-group-ids $SG_ID \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=$INSTANCE_NAME}]" \
  --query "Instances[0].InstanceId" --output text)

echo "Waiting for Public IP..."
sleep 20

PUBLIC_IP=$(aws ec2 describe-instances --instance-id $INSTANCE_ID --query "Reservations[0].Instances[0].PublicIpAddress" --output text)

BUCKET_NAME="$BUCKET_NAME_PREFIX-$RANDOM"
aws s3 mb s3://$BUCKET_NAME

echo "==== SUMMARY ===="
echo "Instance ID: $INSTANCE_ID"
echo "Public IP: $PUBLIC_IP"
echo "Bucket: $BUCKET_NAME"

