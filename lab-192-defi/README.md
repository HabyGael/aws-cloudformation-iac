# Lab 192 – CloudFormation Challenge: a Private Server in a Custom VPC

🇫🇷 [Version française](README.fr.md)

## The problem
This time there were no step-by-step instructions: I had to **write a CloudFormation template on my own** that builds a complete network for a fictional coffee roaster (« Brûlerie »), with a server that stays **out of reach from the internet**. The lab environment added constraints:
- Only the console was allowed (the lab terminal had no permissions)
- Reading SSM parameters was blocked, so the AMI ID had to be provided by hand
- `validate-template` was unavailable, so I validated the template **locally with `cfn-lint`** before uploading it

## What I built
A template ([`vpc-private-server.yaml`](vpc-private-server.yaml)) with the 6 resources of the challenge, correctly linked together:

| Resource | Role |
|---|---|
| VPC `10.0.0.0/16` | The private network |
| Internet gateway | The door between the VPC and the internet |
| Gateway attachment | Links the gateway to the VPC (otherwise it stays *Detached*) |
| Private subnet `10.0.1.0/24` | No public IP assigned at launch (`MapPublicIpOnLaunch: false`) |
| Security group | SSH (port 22) allowed from anywhere, inside **my** VPC |
| t3.micro server | In the private subnet, protected by the security group |

## Architecture

```mermaid
flowchart LR
    Internet((Internet)) --- IGW["Internet gateway<br/>Attached"]
    IGW --- VPC
    subgraph VPC["VPC 10.0.0.0/16"]
        subgraph Private["Private subnet 10.0.1.0/24"]
            EC2["t3.micro server<br/>private IP 10.0.1.32<br/>no public IP<br/>SSH 22 allowed"]
        end
    end
```

## Results
The stack `lab192-haby` was created successfully in us-west-2 with a template that passed `cfn-lint`:

![Stack in CREATE_COMPLETE](captures/01-stack-create-complete.png)

![cfn-lint exit code 0](captures/02-cfn-lint-ok.png)

I then checked in the console that every resource is linked to **the same VPC**:

| Check | Value read in the console |
|---|---|
| Internet gateway state / VPC | `Attached` / `vpc-0aead4ec78b91926f` |
| Subnet VPC / CIDR | `vpc-0aead4ec78b91926f` / `10.0.1.0/24` |
| Subnet: auto-assign public IPv4 | `No` |
| Security group VPC / inbound rule | `vpc-0aead4ec78b91926f` / `SSH · 22 · 0.0.0.0/0` |
| Server type / subnet | `t3.micro` / the private subnet above |
| Server private / public IPv4 | `10.0.1.32` / **none** |

## Key concepts I had to understand
- **Why the attachment matters:** in the Resources tab, it has no ID of its own (`IGW|vpc-…`) because it is a link, not an object. Without it, the gateway exists but is *Detached* and useless.
- **Why the server is unreachable even with SSH open to `0.0.0.0/0`:** the security group only says *who is allowed in*. To be reached from the internet, the server would also need a **public IP address**, which the private subnet does not assign.
- **Why CloudFormation creates the server last:** each `!Ref` creates a dependency. The server references the subnet and the security group, so CloudFormation needs their IDs first and creates them before the server.

## A real problem I solved

| Step | What happened |
|---|---|
| **Symptom** | On the *Review and create* page, the console showed *"The template appears to have changed since upload."* After `CREATE_COMPLETE`, my resources were named `brulerie-haby-…` instead of the names I expected. |
| **Hypothesis** | The stack was created from an **older version** of my `.yaml` file, because I had edited it after uploading it. |
| **Test** | I opened the stack's **Template** tab and compared it with my local file: the tags matched the old version, which confirmed the hypothesis. |
| **Fix** | Rather than updating a stack that was already `CREATE_COMPLETE`, I used the exact content of the Template tab as my final template, so that my file matches what is really deployed, and validated it again with `cfn-lint`. |

**What I learned:** the deployed template is the source of truth, not the file on my computer. The **Template** tab of a stack shows exactly what CloudFormation used.

## What I would do differently in production
- Restrict SSH to an administrator IP or a bastion host, or better, use **Session Manager** with no port open at all
- Add a **NAT gateway** (or VPC endpoints) so the private server can download updates
- Spread subnets over **two Availability Zones**
- Read the AMI ID from **SSM Parameter Store** (blocked in the lab) to always get the latest image
- Keep the template in Git and deploy it through a **CI/CD pipeline**, so the deployed version always matches the repository

---
*Project completed as part of the AWS re/Start program. The challenge instructions belong to AWS and my college; this folder contains my own template and results.*
