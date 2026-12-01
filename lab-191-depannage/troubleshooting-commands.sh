#!/bin/bash
# Lab 191 - Troubleshooting a CloudFormation deployment
# The AWS CLI commands I used to deploy, watch and diagnose the stack.
# Run them one block at a time from a host with the AWS CLI configured.

STACK=myStack

# 1. Create the stack from the template
aws cloudformation create-stack \
  --stack-name "$STACK" \
  --template-body file://template1.yaml \
  --capabilities CAPABILITY_NAMED_IAM \
  --parameters ParameterKey=KeyName,ParameterValue=vockey

# 2. Watch each resource's status, refreshed every 5 seconds (-d highlights changes)
watch -n 5 -d \
  aws cloudformation describe-stack-resources \
  --stack-name "$STACK" \
  --query 'StackResources[*].[ResourceType,ResourceStatus]' \
  --output table

# 3. Find out WHY the creation failed: keep only the CREATE_FAILED events (JMESPath filter)
aws cloudformation describe-stack-events \
  --stack-name "$STACK" \
  --query "StackEvents[?ResourceStatus == 'CREATE_FAILED']"

# 4. Delete the failed stack, then recreate it WITHOUT automatic rollback,
#    so the resources stay in place and can be inspected
aws cloudformation delete-stack --stack-name "$STACK"

aws cloudformation create-stack \
  --stack-name "$STACK" \
  --template-body file://template1.yaml \
  --capabilities CAPABILITY_NAMED_IAM \
  --on-failure DO_NOTHING \
  --parameters ParameterKey=KeyName,ParameterValue=vockey

# 5. Check the overall stack status and the reason for the failure
aws cloudformation describe-stacks \
  --stack-name "$STACK" \
  --output table

# 6. Get the state and public IP of the web server that was kept
aws ec2 describe-instances \
  --filters "Name=tag:Name,Values='Web Server'" \
  --query 'Reservations[].Instances[].[State.Name,PublicIpAddress]'
