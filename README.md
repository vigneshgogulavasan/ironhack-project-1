# Project 1: the Voting App on three AWS servers

This is the repository of Project 1 of the Ironhack DevOps and Cloud Engineering bootcamp. **Fork it and work in your fork.** The brief, with everything you must build, is in the course.

## What is here

| Path | What it is |
|------|------------|
| `vote/`, `worker/`, `result/` | The application: five services in three languages (Redis and PostgreSQL are the other two). **You may not change this code.** You configure it from the outside |
| `terraform/` | Your infrastructure. `providers.tf` and `variables.tf` are given because the teardown proof relies on them. The other files are yours |
| `deploy.sh` | Your deployment script. It only has a few lines of advice |
| `systemd/` | Your unit files, one per service |
| `verify-teardown.sh` | After your `terraform destroy`, it proves nothing that bills is left in AWS |
| `.lab/handle.sh` | Prints your handle (your IAM user name in lowercase). Terraform and the teardown proof use it. **Do not delete it** |
## Overview

The application allows users to vote between two options (Cats 🐱 or Dogs 🐶) and displays live voting results.

The infrastructure consists of three EC2 instances running five services across three programming languages: Python, .NET, and Node.js, alongside Redis and PostgreSQL.

The main objective is to build a secure, reproducible AWS infrastructure using Terraform, where application services are distributed according to their responsibilities.

The entire environment should be deployable directly from the repository without manually configuring individual servers or modifying the application code.

The expected workflow is:
1. Fork and clone the repository.
2. Configure AWS credentials.
3. Deploy the infrastructure and application.
4. Access and verify the application.
5. Destroy the infrastructure.
6. Verify that all billable AWS resources have been removed.

## Prerequisites

Before getting started, make sure you have:

* An AWS account with the required permissions.
* AWS CLI installed and configured.
* Terraform installed.
* Git installed.
* SSH client installed.
* An Ubuntu environment (WSL on Windows or an OrbStack machine on macOS).

## Repository Setup
1. Fork this repository to your GitHub account.
2. Clone your fork into your Ubuntu environment.

```bash
git clone https://github.com/<YOUR-USERNAME>/ironhack-project-1.git
cd ironhack-project-1
```

## Application Flow

The voting application consists of five services communicating across three programming languages.

The voting process follows this sequence:

1. A user submits a vote through the browser.
2. The **Vote service (Python)** receives the vote on port 80.
3. The vote is temporarily stored in **Redis** on port 6379.
4. The **Worker service (.NET)** retrieves the vote from Redis.
5. The worker stores the processed vote in **PostgreSQL** on port 5432.
6. The **Result service (Node.js)** queries PostgreSQL every second.
7. The browser displays the updated voting totals.

## Architecture

![AWS Voting App Architecture](assests/arch.png)
The infrastructure is deployed inside a dedicated AWS VPC with the CIDR block 10.14.0.0/16, divided into one public subnet and one private subnet.

Three EC2 instances are deployed across these subnets to separate the application's presentation layer, background processing, and data storage.

## AWS Infrastructure Overview

|Component|	Configuration	|Purpose|
|:--------:|:--------:|:--------:|
|VPC	|10.14.0.0/16|	Provides an isolated network for the application infrastructure.
|Public subnet|	Public subnet	|Hosts the web server.
|Private subnet	|Private subnet	|Hosts the worker and data servers.
|Internet Gateway (IGW)	|Attached to VPC|	Provides internet connectivity to resources in the public subnet.
|NAT Gateway	|Public subnet	|Enables outbound internet connectivity for private subnet instances.
|Web server|	EC2 – Public subnet	|Runs vote.service and result.service.
|Worker server	|EC2 – Private subnet|	Runs worker.service.
|Data server	|EC2 – Private subnet|	Hosts Redis and PostgreSQL.
|Security Groups	|Attached to EC2 instances|	Control inbound and outbound network traffic.

##AWS Networking and Security

The network architecture provides controlled internet connectivity while keeping internal application and database services isolated from direct public access.

#### Internet Gateway (IGW)

An Internet Gateway is attached to the VPC to provide internet connectivity to resources in the public subnet.

The public subnet route table contains a default route (0.0.0.0/0) pointing to the Internet Gateway.

#### NAT Gateway

A NAT Gateway is deployed in the public subnet to provide outbound internet access to instances in the private subnet.

The private subnet route table directs external traffic (0.0.0.0/0) through the NAT Gateway.

This allows private instances to download packages, install dependencies, and receive software updates without requiring public IP addresses or direct inbound internet access.

#### Security Groups

Security Groups provide instance-level network access control.

The infrastructure follows the principle of least privilege by allowing only the required communication between application components.

* Web server: Accepts public application traffic on ports 80 and 8080, along with restricted SSH access.
* Worker server: Accepts administrative SSH connections through the web server.
* Data server: Allows Redis and PostgreSQL connections only from authorized application servers.
* Private instances: Are not directly accessible from the internet.

This combination of subnet isolation, controlled routing, NAT Gateway, and Security Groups provides a secure network foundation for the application.

## Repository Structure
```
.
├── vote/                  # Python voting application
├── worker/                # .NET background worker
├── result/                # Node.js results application
├── terraform/             # Infrastructure as Code
│   ├── bootstrap/         # S3 backend bootstrap configuration
│   │   ├── bucket.tf
│   │   └── outputs.tf
│   ├── userdata/          # EC2 user-data script templates
│   │   ├── data.sh.tftpl
│   │   ├── result.sh.tftpl
│   │   ├── web.sh.tftpl
│   │   └── worker.sh.tftpl
│   ├── providers.tf
│   ├── variables.tf
│   ├── keypair.tf
│   ├── network.tf
│   ├── security.tf
│   ├── servers.tf
│   └── outputs.tf
├── systemd/               # Systemd service unit files
├── deploy.sh              # Infrastructure and application deployment
├── ssh_config             # SSH configuration
├── .known_hosts           # Dedicated SSH known-hosts file
├── verify-teardown.sh     # AWS resource cleanup verification
└── README.md
```

## Deployment Guide

#### 1. Deploy the Infrastructure and Application

From the project root directory, make the deployment script executable and run it:

```bash
chmod +x deploy.sh
./deploy.sh
```

The deployment script automates the following steps:

1. Checks and bootstraps the S3 bucket used for storing Terraform state, if it does not already exist.
2. Provisions the AWS infrastructure using Terraform.
3. Configures the EC2 instances and deploys the application services.
4. Stores the Terraform state in the S3 bucket.

Once deployment is complete, the script displays the IP addresses of the provisioned instances:

* Web server: Public and private IP addresses.
* Worker server: Private IP address.
* Data server: Private IP address.

The application code in vote/, worker/, and result/ remains unchanged. All infrastructure and deployment configurations are handled externally.

#### 2. Configure SSH Access

The web server acts as the public entry point and SSH jump host. The worker and data servers are accessible through it using SSH ProxyJump.

Update the ssh_config file in the project root with the IP addresses generated by Terraform.

Example configuration:

```sshconfig
Host votingapp-*
    User ubuntu
    IdentityFile ./votingapp.pem
    IdentitiesOnly yes
    UserKnownHostsFile ./.known_hosts
    StrictHostKeyChecking accept-new

Host votingapp-web
    HostName <WEB_PUBLIC_IP>

Host votingapp-data
    HostName <DATA_PRIVATE_IP>
    ProxyJump votingapp-web

Host votingapp-worker
    HostName <WORKER_PRIVATE_IP>
    ProxyJump votingapp-web
```

Connect to the servers using:

```bash
ssh -F ssh_config votingapp-web
ssh -F ssh_config votingapp-worker
ssh -F ssh_config votingapp-data
```

#### Why ProxyJump?

SSH ProxyJump establishes a connection through the public web server before connecting to the private instance.

Using IdentitiesOnly yes ensures SSH offers only the explicitly configured identity instead of trying every key loaded in your SSH agent.

Keeping the SSH configuration and known-hosts file inside the repository also avoids modifying your personal ~/.ssh/config and ~/.ssh/known_hosts files.

#### After destroying and rebuilding the infrastructure:

* Update the IP addresses in ssh_config.
* Remove outdated entries from .known_hosts if the server host keys have changed.

This is expected because newly provisioned instances may have different host keys.

#### 3. Access the Application

Once deployment is complete, access the applications through your web server's public IP address.

##### Voting application:

```
http://<WEB_PUBLIC_IP>:80
```

##### Live results:

```
http://<WEB_PUBLIC_IP>:8080
```

Submit votes through the voting page and verify that the results page reflects the updated voting totals.


### Verification and Troubleshooting

If the application is not working as expected, first verify that the corresponding systemd services are running.

Check the service status on the relevant server:

```
sudo systemctl status <SERVICE_NAME>
```

Inspect the service logs for errors:

```
sudo journalctl -u <SERVICE_NAME> -f
```

Useful checks include:

* Verify that all three EC2 instances are running.
* Confirm that the web server is accessible through its public IP.
* Check that the worker and data servers are reachable through SSH ProxyJump.
* Verify that Redis and PostgreSQL are accepting connections from authorized services.
* Ensure all application services are running successfully.
* Check that votes are processed and the results page displays updated totals.

## Teardown and Cost Management

AWS resources can generate charges even when the application is not actively being used.
Destroy the infrastructure whenever it is no longer needed.

From the Terraform directory:

```
cd terraform
terraform destroy
```

Review and confirm the destruction.

After Terraform has finished, return to the project root and execute the teardown verification script:

```
cd ..
chmod +x verify-teardown.sh
./verify-teardown.sh
```

The verification script checks that no billable AWS resources associated with the project remain.

**Important**: Run verify-teardown.sh after every terraform destroy. Remember to destroy unused infrastructure at the end of each working session to avoid unnecessary AWS charges.

## Reproducibility

A key objective of this project is complete infrastructure reproducibility.
The entire environment should be provisioned and deployed using only the repository, without undocumented manual changes or modifications to the application code.

A successful destroy-and-rebuild cycle should require only the documented steps in this README.