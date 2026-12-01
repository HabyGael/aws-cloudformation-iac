# Lab 191 – Troubleshooting a CloudFormation Deployment

🇫🇷 [Version française](README.fr.md)

## The problem
A CloudFormation stack that fails rolls back by default: it deletes everything it created. That keeps the account clean, but it also deletes the evidence. In this lab, I had to deploy a stack that failed, find the cause of the failure from the command line, and keep the resources in place to investigate.

## What I did
Everything was done with the **AWS CLI** from a Linux host, without the console:

1. **Learned JMESPath**, the query language of the `--query` option, to extract only the information I need from long JSON outputs
2. **Deployed the stack** (VPC, subnet, security group, S3 bucket, web server and a `WaitCondition`) and **watched it live**
3. **Diagnosed the failure** by filtering the stack events
4. **Recreated the stack with `--on-failure DO_NOTHING`** to disable the rollback and keep the web server for analysis

My commands are in [`troubleshooting-commands.sh`](troubleshooting-commands.sh).

## How the failure works

```mermaid
sequenceDiagram
    participant CFN as CloudFormation
    participant EC2 as Web Server (EC2)
    participant WC as WaitCondition
    CFN->>EC2: Create the instance + run the user data script
    CFN->>WC: Wait for 1 success signal (timeout: 60 s)
    EC2--xWC: No success signal sent
    WC-->>CFN: Timeout: "Received 0 conditions when expecting 1"
    CFN->>CFN: CREATE_FAILED → automatic rollback
```

A `WaitCondition` pauses the stack until the server confirms, at the end of its startup script, that its installation succeeded. If the script fails, the signal never arrives and the whole stack fails, **even though the server itself was created correctly**.

## Step by step

### 1. Querying JSON with JMESPath
Before touching the stack, I practised JMESPath on a sample of `describe-stack-resources` output. For example, keeping only the EC2 instances:

![JMESPath filter](captures/01-jmespath-filter.png)

### 2. Deploying the stack

![create-stack](captures/02-create-stack.png)

I watched each resource being created with `watch`, refreshed every 5 seconds. Every resource reached `CREATE_COMPLETE`… except the `WaitCondition`, stuck in `CREATE_IN_PROGRESS`:

![WaitCondition in progress](captures/03-waitcondition-in-progress.png)

Then the rollback started: CloudFormation deleted the resources one by one, including the web server.

![Rollback](captures/04-rollback.png)

### 3. Finding the cause
Rather than scrolling through dozens of events, I filtered only the `CREATE_FAILED` events with a JMESPath query. The reason is explicit: **the WaitCondition timed out without receiving any signal**.

![WaitCondition timeout](captures/05-waitcondition-timeout.png)

### 4. Keeping the resources to investigate
I deleted the failed stack and recreated it with `--on-failure DO_NOTHING`:

![Recreate with DO_NOTHING](captures/06-recreate-do-nothing.png)

This time, the `WaitCondition` fails, but **the instance stays in `CREATE_COMPLETE`**:

![Instance kept](captures/07-instance-kept.png)

The stack is in `CREATE_FAILED` and the web server is `running`, with a public IP address I can connect to in order to read its logs (`/var/log/cloud-init-output.log`):

![describe-stacks](captures/08-describe-stacks.png)


## Challenges and solutions

| Problem | Cause | Solution |
|---|---|---|
| The stack fails but every resource looks healthy | Only the `WaitCondition` fails; it is easy to miss among a dozen resources | Filter the events with `--query "StackEvents[?ResourceStatus == 'CREATE_FAILED']"` |
| The rollback deletes the server I want to inspect | Default CloudFormation behaviour | Recreate the stack with `--on-failure DO_NOTHING` |
| CLI outputs are long and hard to read | Raw JSON | Use JMESPath (`--query`) and `--output table` |

**What I learned:** a failed stack does not always mean a failed resource. The `ResourceStatusReason` field gives the real cause, and disabling the rollback (in a test environment only) lets you investigate on the actual server instead of guessing.

## What I would do differently in production
- Keep the **default rollback** in production, and use `DO_NOTHING` only in a test environment
- Send the server logs to **CloudWatch Logs** to read them without connecting by SSH
- Use **`cfn-init` and `cfn-signal`** with a `CreationPolicy` rather than a separate `WaitCondition`
- Set a **realistic timeout** for the installation (60 seconds is short)
- Never type access keys in a terminal that is being recorded: use an **IAM role** on the instance

---
*Project completed as part of the AWS re/Start program. The lab instructions and the starting template belong to AWS; this folder contains my commands, my diagnosis and my results.*
