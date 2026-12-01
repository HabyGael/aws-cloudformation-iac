# Lab 190 – Automating Infrastructure with CloudFormation

🇫🇷 [Version française](README.fr.md)

## The problem
Building infrastructure by hand in the console is slow, and it is easy to miss a step. With Infrastructure as Code, the whole infrastructure is described in a file: you create it, change it and delete it with a single command, the same way every time.

## What I built
A CloudFormation template ([`infrastructure.yaml`](infrastructure.yaml)) that I evolved in three steps, as you would in a real project:

1. **Networking**: VPC, internet gateway, public subnet, route table and security group
2. **Storage**: added an S3 bucket through a stack **update**, without recreating the network
3. **Compute**: added an EC2 server linked to the network and the security group with `!Ref`

Finally, I deleted the stack, which automatically deletes every resource it created.

## Architecture

```mermaid
flowchart TB
    Internet((Internet)) --> IGW[Internet gateway]
    subgraph VPC["VPC 10.0.0.0/16"]
        IGW --> RT[Route table<br/>0.0.0.0/0 → gateway]
        subgraph Public["Public subnet 10.0.0.0/24"]
            EC2["App Server<br/>t3.micro<br/>security group: HTTP 80"]
        end
        RT --> Public
    end
    S3[(S3 bucket<br/>encrypted, public access blocked)]
```

## Services used

| Service | Role in the project |
|---|---|
| AWS CloudFormation | Creates, updates and deletes all resources from the template |
| Amazon VPC | Isolated network with a public subnet and its route to the internet |
| Amazon EC2 | Application server (t3.micro, Amazon Linux 2023) |
| Amazon S3 | Object storage |
| AWS Systems Manager Parameter Store | Provides the latest Amazon Linux AMI ID, in any region |

## What I added beyond the lab
- **Secured S3 bucket**: default encryption and all public access blocked (in the lab, the bucket had no properties)
- **No SSH port open**: the security group only allows HTTP
- **Parameters for the IP ranges**: the same template can be reused with other CIDRs
- **Outputs**: the VPC ID, bucket name and server ID are displayed after deployment
- **Comments** in the template explaining each block

## Challenges and solutions

| Problem | Cause | Solution |
|---|---|---|
| `Map keys must be unique` error during the update | The bucket was mis-indented and ended up **inside** the VPC block | Put the bucket back at the same indentation level as the other resources (2 spaces under `Resources:`) |
| The AMI parameter was not recognized | I had placed it under `Resources:` instead of `Parameters:` | Move it to the `Parameters:` section |
| `cfn-lint` error E3031 on the security group | AWS rejects apostrophes in `GroupDescription` | Rewrite the description without an apostrophe |

**The indentation error**, flagged by VS Code: `MyS3Bucket` is shifted by two spaces and becomes a key of the `LabVPC` block.

![Map keys must be unique error](captures/01-erreur-indentation.png)

**The AMI parameter placed under `Resources:`** (the editor underlines the references in red)…

![AMI parameter in the wrong section](captures/02-parametre-mal-place.png)

**…then moved to `Parameters:`**, where it belongs:

![AMI parameter fixed](captures/03-correction-parametres.png)

**What I learned:** in YAML, indentation is not formatting, it is the structure of the file. And it is better to validate the template with `cfn-lint` **before** deploying, rather than waiting for the error in the console.

## Deploy and delete

```bash
# Validate the template
cfn-lint infrastructure.yaml

# Create the stack
aws cloudformation deploy \
  --template-file infrastructure.yaml \
  --stack-name lab190

# Show the outputs
aws cloudformation describe-stacks --stack-name lab190 \
  --query "Stacks[0].Outputs"

# Delete the stack and all its resources
aws cloudformation delete-stack --stack-name lab190
```

> The bucket must be empty for the deletion to succeed.

## Results

During the lab, I deployed the stack in the us-west-2 (Oregon) region.

**All 10 stack resources created successfully**, including the S3 bucket (`MyS3Bucket`) and the server (`MyEC2Instance`) added through updates:

![Resources in CREATE_COMPLETE](captures/04-ressources-create-complete.png)

**The stack parameters**: the AMI is resolved automatically from the Parameter Store path. I chose a `10.0.0.0/20` VPC (4,096 addresses):

![Stack parameters](captures/05-parametres-pile.png)

I then deleted the stack, which removed its 10 resources.

> Account ID and console URL are masked in the screenshots.

## What I would do differently in production
- Place the server in a **private subnet**, behind a load balancer
- Use **two Availability Zones** for high availability
- Give the server an **IAM role** with only the permissions it needs on the bucket
- Access the server with **Session Manager** instead of SSH
- Add **HTTPS** (port 443) with a certificate
- Deploy the template with a **CI/CD pipeline** (GitHub Actions) instead of by hand

---
*Project completed as part of the AWS re/Start program. The lab instructions belong to AWS; this repository contains my own version of the template and my results.*
