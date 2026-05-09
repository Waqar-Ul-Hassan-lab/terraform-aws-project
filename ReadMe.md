# Terraform AWS — EC2 + ALB Demo (Detailed HOW-TO)

This repository provisions a small AWS environment with Terraform:

- A VPC with two public subnets
- An Internet Gateway and route table
- Security Group allowing HTTP (80) and SSH (22)
- An S3 bucket with versioning and ownership controls
- Two EC2 instances (user-data bootstraps Apache web servers)
- An Application Load Balancer (ALB) with a target group and listener

The load balancer DNS is exported as an output so you can open the site after apply.

## Prerequisites
- AWS CLI configured or environment variables (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`).
- Terraform 1.0+ installed.
- (Optional) An S3 bucket + DynamoDB table for remote state when collaborating.

## What to customize (quick reference)
- Region: set in `provider.tf` (default `us-east-1`).
- VPC CIDR: variable `cidr` in `variables.tf` (default `10.0.0.0/16`).
- Instance AMI: data source `aws_ami.ubuntu` in `main.tf` (Ubuntu 22.04 by owner id).
- Instance type: change `instance_type` in `main.tf` (currently `t3.micro`).
- User-data scripts: `userdata1.sh` and `userdata2.sh` create a simple Apache site.

## Detailed quick start
1. Initialize Terraform providers and modules:

```bash
terraform init
```

2. (Recommended) Create a `terraform.tfvars` or export variables via CLI. Example shown below.

3. Review the plan and save it to a file:

```bash
terraform plan -out=tfplan
```

4. Apply the saved plan:

```bash
terraform apply tfplan
```

5. After apply completes, get the ALB DNS from output and open it in a browser:

```bash
terraform output loadbalancerdns
```

6. When finished, destroy resources:

```bash
terraform destroy
```

## `terraform.tfvars.example`
Create a `terraform.tfvars` from this example to override defaults:

```
# VPC CIDR
cidr = "10.0.0.0/16"

# Example: you could add other variables here if you extend the module
```

## Variables (present in this repo)
- `cidr` (default `10.0.0.0/16`) — VPC CIDR range. Edit in `variables.tf` or set in `terraform.tfvars`.

## What the user-data scripts do
- `userdata1.sh` and `userdata2.sh` install Apache (`apache2`), optionally install the AWS CLI, and write a simple `index.html` showing the instance ID and some sample images. They then enable and start the webserver.

If you want to serve images from the S3 bucket created by this project, uncomment and update the `aws s3 cp` line in the scripts and ensure the instance has IAM permissions to read the bucket (add an instance profile / IAM role).

## Outputs
- `loadbalancerdns` — the ALB DNS name. Use this to access the web front-end.

## Security & best practices
- Do not expose SSH (port 22) to the entire internet in production. Replace `cidr_blocks = ["0.0.0.0/0"]` for SSH with a narrower CIDR or remove SSH ingress and use Session Manager.
- Use an S3 backend with state locking (DynamoDB) for teams. Example backend block:

```hcl
terraform {
	backend "s3" {
		bucket         = "your-terraform-state-bucket"
		key            = "terraform-aws-demo/terraform.tfstate"
		region         = "us-east-1"
		dynamodb_table = "terraform-locks"
	}
}
```

- Avoid committing credentials or sensitive data; use `terraform.tfvars` in `.gitignore`.

## Extending this project (next steps)
- Add an IAM role and attach it to EC2 instances so user-data can download from S3 securely.
- Add HTTPS support to the ALB with ACM certificates.
- Make AMI, instance_type, and number of instances configurable variables.

## Troubleshooting
- If instances fail to serve content, SSH into one (if allowed) and check `/var/log/cloud-init-output.log` and Apache logs in `/var/log/apache2/`.
- If ALB health checks fail, confirm the target group health check path and instance security group allow traffic from the ALB.

---
If you'd like, I can:
- add `terraform.tfvars.example` to the repo,
- create a `Makefile` with common commands,
- or add an example S3 backend block in `provider.tf`.


