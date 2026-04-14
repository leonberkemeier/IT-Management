# Predictive IT Resource Management Architecture

This project provides a modular Terraform configuration to build a reference architecture that demonstrates the transition from reactive to predictive IT resource management on AWS. 

## Overview

The architecture features a full web fleet receiving simulated, cyclical traffic patterns. By viewing the generated CloudWatch Dashboard, you can observe the direct correlation between incoming request surges and compute utilization, paving the way for Predictive Scaling policies.

### Architecture Diagram

```text
+-----------------------------------------------------------------------------------+
|                                 AWS Cloud                                         |
|                                                                                   |
|  +-----------------------------------------------------------------------------+  |
|  |                              VPC (10.0.0.0/16)                              |  |
|  |  +-----------------------+                    +--------------------------+  |  |
|  |  | Availability Zone A   |                    | Availability Zone B      |  |  |
|  |  |                       |                    |                          |  |  |
|  |  |  [ Public Subnet 1 ]  |                    |   [ Public Subnet 2 ]    |  |  |
|  |  |   +---------------+   |                    |                          |  |  |
|  |  |   | Simulation EC2|============================>| HTTP (:80)          |  |  |
|  |  |   | (Load Gen)    |   |                    |    v                     |  |  |
|  |  |   +---------------+   |                    |    +---------------+     |  |  |
|  |  |           |           |                    |    |   ALB Node 2  |     |  |  |
|  |  |           | HTTP      |                    |    +---------------+     |  |  |
|  |  |           | (:80)     |                    |          |               |  |  |
|  |  |   +-------v-------+   |                    |          |               |  |  |
|  |  |   |   ALB Node 1  |   |                    |          |               |  |  |
|  |  |   +---------------+   |                    |          |               |  |  |
|  |  +-----------|-----------+                    +----------|---------------+  |  |
|  |              |                                           |                  |  |
|  |  +-----------v-----------+                    +----------v---------------+  |  |
|  |  |  [ Private Subnet 1]  |                    |  [ Private Subnet 2 ]    |  |  |
|  |  |   +---------------+   |                    |    +---------------+     |  |  |
|  |  |   | ASG Instance  |   |                    |    | ASG Instance  |     |  |  |
|  |  |   | (Nginx)       |   |                    |    | (Nginx)       |     |  |  |
|  |  |   +---------------+   |                    |    +---------------+     |  |  |
|  |  |   | NAT GW Route  |   |                    |    | NAT GW Route  |     |  |  |
|  |  +-----------------------+                    +--------------------------+  |  |
|  +-----------------------------------------------------------------------------+  |
|                                                                                   |
|  +-----------------------------------------------------------------------------+  |
|  |                           CloudWatch Dashboard                              |  |
|  |    [ ALB Request Count Metrics ]       [ ASG CPU Utilization Metrics ]      |  |
|  +-----------------------------------------------------------------------------+  |
+-----------------------------------------------------------------------------------+
```

## Architecture Modules

### How It Scales (Reactive vs. Predictive)
As configured currently, the Auto Scaling Group (ASG) spans multiple Availability Zones to ensure **High Availability**, establishing a minimum of `2` and a maximum of `5` instances.

However, to demonstrate **Predictive Scaling**, we rely on the specific architecture of the `simulation` module. Because the custom cron-driven script strictly limits traffic using cyclical sine wave mathematics, the CloudWatch Dashboard establishes highly predictable historical datasets (`RequestCounts` and `CPUUtilization`).

Once you add an AWS **Predictive Scaling Policy** to the ASG, AWS uses Machine Learning to analyze this dashboard data. Over a few days, it will recognize the mathematical "day/night" and "weekend" patterns. It will then automatically pre-provision EC2 instances *before* the sine wave traffic hits its peak, transitioning you from a *Reactive* architecture (waiting for lag/CPU thresholds) to a *Predictive* architecture (staying ahead of the curve).

### 1. Infrastructure Module (`modules/infrastructure`)
Acts as the **Target System**. It provisions:
*   **Networking:** A VPC with 2 public and 2 private subnets across two Availability Zones, managed via NAT Gateways and an Internet Gateway.
*   **Load Balancing:** An Application Load Balancer (ALB) resting in the public subnets.
*   **Compute:** An Auto Scaling Group (ASG) deployed in the private subnets. Instances are launched using a Launch Template (Amazon Linux 2023, `t3.micro`).
*   **Web Server:** A `user_data` script automatically installs and enables Nginx to serve requests on port 80.
*   **Security:** Strict Security Group chains where the ALB accepts `0.0.0.0/0` on port 80, but the ASG only accepts traffic originating from the ALB on port 80.

### 2. Simulation Module (`modules/simulation`)
Acts as the **Workload Generator**. It provisions:
*   **Compute:** A standalone `t3.micro` EC2 instance in the public subnet, entirely isolated from the ASG.
*   **Scripting & Logic:** A dynamic Bash script deployed via `user_data`. It uses `bc -l` math to calculate a daily **Sine Wave** traffic pattern, slowly peaking throughout the day and dropping at night. It also applies a **Weekend Surge** multiplier if the current day is Saturday or Sunday.
*   **Automation:** A cronjob configures the system to execute the traffic script every minute (`* * * * *`), firing a calculated number of concurrent `curl` requests directly at the ALB's DNS name.

### 3. Monitoring Module (`modules/monitoring`)
Acts as the **Visibility Layer**. It provisions:
*   **Dashboard:** A comprehensive AWS CloudWatch Dashboard (`PredictiveAnalyticsAssignment-Dashboard`).
*   **Widgets:** 
    *   `ALB RequestCount`: Tracks the total incoming simulated requests, highlighting the sine wave and surge patterns (1-minute granularity, `Sum`).
    *   `ASG CPUUtilization`: Tracks the average fleet processing load (1-minute granularity, `Average`).

---

## Directory Structure
```text
.
├── main.tf
├── variables.tf
├── outputs.tf
├── README.md
└── modules/
    ├── infrastructure/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── monitoring/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    └── simulation/
        ├── main.tf
        ├── outputs.tf
        └── variables.tf
```

---

## Prerequisites

*   [Terraform](https://developer.hashicorp.com/terraform/downloads) installed (`>= 1.0.0`).
*   [AWS CLI](https://aws.amazon.com/cli/) installed and configured (`aws configure`) with credentials capable of creating IAM, EC2, VPC, and CloudWatch resources.

---

## Deployment Guide

1. **Initialize Terraform:**
   Downloads the necessary AWS provider plugins and initializes the modules.
   ```bash
   terraform init
   ```

2. **Preview Changes:**
   Generates an execution plan showing what resources will be created.
   ```bash
   terraform plan
   ```

3. **Deploy Infrastructure:**
   Applies the terraform plan to provision the resources in your account.
   ```bash
   terraform apply
   ```
   *(Type `yes` when prompted to confirm).*

4. **Verify Deployment:**
   Wait 10-15 minutes after deployment. Navigate to the **AWS Console > CloudWatch > Dashboards**. You will see the metrics populate as the cronjob executes minutely on the simulation server.

---

## ⚠️ Cost and Free Tier Warning

**This architecture is NOT fully covered by the AWS Free Tier.** Leaving this running 24/7 for a month will cost approximately **$80 - $100**.

**Primary Cost Drivers:**
*   **NAT Gateways:** Deployed for enterprise-grade security (private subnets). This incurs an hourly cost totaling ~$65/month.
*   **EC2 Compute Hours:** The Free Tier covers 750 hours of `t2/t3.micro` usage. Running 3 instances (1 simulation + 2 ASG minimum) concurrently burns 2,160 hours monthly, resulting in compute overage charges.
*   **Application Load Balancer:** If your AWS account is older than 12 months, ALB hourly limits may apply.

**Mitigation:** 
For assignments or testing, this infrastructure will only cost cents if run for a few hours. **Always tear down the environment immediately after testing.**

---

## Clean Up

To prevent ongoing AWS charges, destroy all provisioned resources when you are finished testing:

```bash
terraform destroy
```
*(Type `yes` when prompted to confirm).*
