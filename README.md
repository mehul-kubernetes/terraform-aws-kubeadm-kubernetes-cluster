# Terraform AWS Kubernetes Cluster (`kubeadm`)

This repository provisions a **Kubernetes cluster** on AWS using **Terraform** and **`kubeadm`**, consisting of one control plane node and two worker nodes.

---

## Architecture Overview

The Terraform configuration creates a VPC network, security group, SSH key pair, and three EC2 instances provisioned sequentially in dependency order:

```text
Internet
   │
   ▼
[Internet Gateway] (k8s-cluster-igw)
   │
   ▼
[Public Subnet: 173.30.1.0/24 | us-east-2a] (VPC: 173.30.0.0/16)
   │
   ├──► controlplane01 (173.30.1.10 | t3.medium)  ── Control Plane (kubeadm init)
   ├──► workernode01   (173.30.1.11 | t3.micro)   ── Worker Node (kubeadm join)
   └──► workernode02   (173.30.1.12 | t3.micro)   ── Worker Node (kubeadm join)
```

### Sequential Provisioning Flow

In `main.tf`, each EC2 module uses `depends_on` so the cluster bootstraps in order:

1. **`controlplane01`** — Bootstraps the Kubernetes control plane node.
2. **`workernode01`** — Configures the node and joins as a worker.
3. **`workernode02`** — Configures the node and joins as a worker.

Each node automatically downloads and executes its corresponding setup and join scripts from [`mehul-kubernetes/k8scluster-config-scripts`](https://github.com/mehul-kubernetes/k8scluster-config-scripts/tree/main/aws) via Terraform `remote-exec` provisioners.

---

## Repository Structure

```text
.
├── main.tf                  # Root module wiring VPC, SG, KeyPair, and EC2 instances
├── provider.tf              # AWS provider configuration
├── versions.tf              # Terraform (>= 1.12.0) and AWS provider (~> 6.0) constraints
├── variables.tf             # Root input variable definitions
├── terraform.tfvars         # Default values (us-east-2, CIDRs, SG rules, EC2 nodes)
├── output.tf                # Root outputs (VPC, SG, KeyPair, and EC2 public IPs)
└── modules/
    ├── 01-vpc/              # VPC, public subnet, IGW, default route table & association
    ├── 02-securitygroup/    # Dynamic ingress/egress security group rules
    ├── 03-keypair/          # 4096-bit RSA key generation, AWS KeyPair, local .pem file
    └── 04-ec2/              # EC2 instances + file & remote-exec SSH provisioners
```

---

## Default Infrastructure & Ports

| Resource | Default Configuration |
| :--- | :--- |
| **AWS Region** | `us-east-2` |
| **VPC CIDR** | `173.30.0.0/16` (DNS support & hostnames enabled) |
| **Public Subnet** | `173.30.1.0/24` (`us-east-2a`, auto-assign public IP enabled) |
| **AMI ID** | `ami-03a112ae6a20795ec` (Ubuntu, SSH user: `ubuntu`) |
| **Key Pair** | `k8s-cluster-keypair` (saved locally as `k8s-cluster-keypair.pem` with `0400` permissions) |

### Security Group Rules (`k8s-cluster-sg`)

| Port / Protocol | Purpose | Source CIDR |
| :--- | :--- | :--- |
| `22/tcp` | SSH access | `0.0.0.0/0` |
| `6443/tcp` | Kubernetes API Server | `0.0.0.0/0` |
| All (`-1`) | Outbound egress | `0.0.0.0/0` |

> **Note:** Ingress rules in `terraform.tfvars` are open to `0.0.0.0/0` for lab/demo convenience. Restrict `cidr_blocks` (especially port `22` and `6443`) to your trusted IP ranges for production use.

---

## Prerequisites

1. **Terraform** `>= 1.12.0` installed ([Install Terraform](https://developer.hashicorp.com/terraform/install)).
2. **AWS CLI** installed and configured with credentials that have permissions to manage VPCs, Subnets, Internet Gateways, Route Tables, Security Groups, Key Pairs, and EC2 Instances:
   ```bash
   aws configure
   ```
3. **Network connectivity** from your local machine to the EC2 public IPs on port `22` (required by Terraform's `file` and `remote-exec` SSH provisioners).

---

## Step-by-Step Deployment

### 1. Clone the Repository

```bash
git clone https://github.com/<your-org>/terraform-aws-kubeadm-kubernetes-cluster.git
cd terraform-aws-kubeadm-kubernetes-cluster
```

### 2. Review `terraform.tfvars` (Optional)

Inspect `terraform.tfvars` if you want to customize the region, instance types, or security group CIDRs:

- If you change `aws_region` (default `us-east-2`) or `availability_zone` (default `us-east-2a`), you **must** update `ami_id` on all instances to a valid Ubuntu AMI in your target region.
- The `03-keypair` module automatically generates a new RSA key pair and writes `k8s-cluster-keypair.pem` to the project root (and copies it to `/home/ubuntu/k8s-cluster-keypair.pem` on each node for inter-node operations).

### 3. Initialize Terraform

Download the required providers (`hashicorp/aws`, `hashicorp/tls`, `hashicorp/local`) and initialize the modules:

```bash
terraform init
```

### 4. Validate the Configuration

```bash
terraform validate
```

### 5. Preview the Execution Plan

```bash
terraform plan
```

### 6. Provision the Cluster

```bash
terraform apply
```

Type `yes` when prompted. Because instances are created and provisioned sequentially (`controlplane01` → `workernode01` → `workernode02`), the apply step will take several minutes to complete.

---

## Accessing and Verifying the Cluster

1. **Get the public IP of `controlplane01`** from Terraform outputs:
   ```bash
   terraform output instance_public_ips
   ```
   Or query it directly via the AWS CLI:
   ```bash
   aws ec2 describe-instances \
     --region us-east-2 \
     --filters "Name=tag:Name,Values=controlplane01" "Name=instance-state-name,Values=running" \
     --query "Reservations[].Instances[].PublicIpAddress" \
     --output text
   ```

2. **SSH into `controlplane01`** using the generated private key:
   ```bash
   ssh -i k8s-cluster-keypair.pem ubuntu@<CONTROLPLANE01_PUBLIC_IP>
   ```

3. **Verify all nodes are `Ready`**:
   ```bash
   kubectl get nodes -o wide
   ```
   You should see `controlplane01`, `workernode01`, and `workernode02` joined to the cluster.

---

## Outputs

`output.tf` exports the following root outputs:

- `vpc_ids`
- `subnet_ids`
- `internet_gateway_ids`
- `route_table_ids`
- `route_table_association_ids`
- `security_group_ids`
- `security_group_names`
- `key_pair_ids`
- `key_pair_names`
- `private_key_paths`
- `instance_public_ips` — Map of each EC2 instance name (`controlplane01`, `workernode01`, `workernode02`) to its public IP address

---

## Cleanup

To tear down all AWS resources and remove the locally generated `.pem` file managed by Terraform:

```bash
terraform destroy
```

Type `yes` when prompted to confirm deletion.
