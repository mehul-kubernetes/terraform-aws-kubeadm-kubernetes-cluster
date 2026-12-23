# --------------------------------------------------
# Provider
# --------------------------------------------------

aws_region = "us-east-2"


# --------------------------------------------------
# VPC Configuration
# --------------------------------------------------

vpcs = {
  k8s-cluster-vpc = {
    vpc_cidr = "10.0.0.0/16"
    vpc_name = "k8s-cluster-vpc"
  }
}


# --------------------------------------------------
# Subnet Configuration
# --------------------------------------------------

subnets = {
  k8s-cluster-public-subnet = {
    subnet_cidr       = "10.0.1.0/24"
    subnet_name       = "k8s-cluster-public-subnet-1"
    availability_zone = "us-east-2a"
    vpc_key           = "k8s-cluster-vpc"
  }
}


# --------------------------------------------------
# Internet Gateway Configuration
# --------------------------------------------------

internet_gateways = {
  k8s-cluster-igw = {
    name    = "k8s-cluster-igw"
    vpc_key = "k8s-cluster-vpc"
  }
}


# --------------------------------------------------
# Route Table Configuration
# --------------------------------------------------

route_tables = {
  k8s-cluster-main-rt = {
    name    = "k8s-cluster-main-rt"
    vpc_key = "k8s-cluster-vpc"
    igw_key = "k8s-cluster-igw"
  }
}


# --------------------------------------------------
# Route Table Association Configuration
# --------------------------------------------------

route_table_associations = {
  k8s-cluster-public-association-1 = {
    subnet_key      = "k8s-cluster-public-subnet"
    route_table_key = "k8s-cluster-main-rt"
  }
}


# --------------------------------------------------
# Security Group Configuration
# --------------------------------------------------

security_groups = {
  k8s-cluster-sg = {
    sg_name     = "k8s-cluster-sg"
    description = "Security group for Kubernetes cluster"
    vpc_key     = "k8s-cluster-vpc"

    ingress_rules = [
      {
        description = "Allow HTTP"
        from_port   = 80
        to_port     = 80
        protocol    = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
      },
      {
        description = "Allow HTTPS"
        from_port   = 443
        to_port     = 443
        protocol    = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
      }
    ]

    egress_rules = [
      {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
      }
    ]
  }
}


# --------------------------------------------------
# Key Pair Configuration
# --------------------------------------------------

key_pairs = {
  k8s-cluster-keypair = {
    key_name = "k8s-cluster-keypair"
  }
}


# --------------------------------------------------
# EC2 Instance Configuration
# --------------------------------------------------

instances = {
  controlplane = {
    ami_id        = "ami-03a112ae6a20795ec"
    instance_type = "t3.micro"
    subnet_key    = "k8s-cluster-public-subnet"
    sg_key        = "k8s-cluster-sg"
    key_pair_key  = "k8s-cluster-keypair"
    instance_name = "controlplane"
  }

  node01 = {
    ami_id        = "ami-03a112ae6a20795ec"
    instance_type = "t3.micro"
    subnet_key    = "k8s-cluster-public-subnet"
    sg_key        = "k8s-cluster-sg"
    key_pair_key  = "k8s-cluster-keypair"
    instance_name = "node01"
  }
}