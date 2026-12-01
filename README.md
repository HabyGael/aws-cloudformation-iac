# Infrastructure as Code on AWS with CloudFormation

🇫🇷 [Version française](README.fr.md)

This repository gathers my **Infrastructure as Code** projects completed during the **AWS re/Start** program. Each folder contains my own version of the CloudFormation template, a README explaining my choices and the challenges I faced, and screenshots of my results.

## Projects

| Project | What it demonstrates | Status |
|---|---|---|
| [Lab 190 – Automation with CloudFormation](lab-190-automatisation/) | Create a stack, evolve it through updates (S3 bucket, then EC2 server) and delete it | ✅ Done |
| [Lab 191 – Troubleshooting CloudFormation](lab-191-depannage/) | Diagnose a failed deployment from the CLI, filter events with JMESPath, disable rollback to investigate | ✅ Done |
| [Lab 192 – CloudFormation challenge](lab-192-defi/) | Write on my own a template for a VPC with a private server unreachable from the internet | ✅ Done |

## Skills
- **AWS CloudFormation**: parameters, references (`!Ref`), outputs, stack updates
- **AWS networking**: VPC, subnets, internet gateway, route tables, security groups
- **Best practices**: validation with `cfn-lint`, S3 encryption, least-access principle
- **Debugging**: reading YAML errors and stack events, JMESPath queries, `--on-failure DO_NOTHING`

## Tools
AWS CloudFormation · Amazon VPC · Amazon EC2 · Amazon S3 · AWS CLI · cfn-lint · VS Code · Git

---
*The lab instructions belong to AWS. This repository contains only my own work and results.*
