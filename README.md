# 🚀 Terraform EC2 Instance Project

This guide walks you step by step through creating, configuring, and
testing an EC2 instance on AWS using **Terraform**.

------------------------------------------------------------------------

## 📌 Task 1: Terraform Configuration for EC2 Instance

### Step 1: Create a Project Directory

Open your terminal and create a new directory for your Terraform
project:

``` bash
mkdir terraform-ec2-keypair
cd terraform-ec2-keypair
```

### Step 2: Create the Terraform Configuration File

Create a new file named `main.tf`:

``` bash
nano main.tf
```

### Step 3: Add Terraform Configuration

Paste the following configuration into `main.tf` (customize region, AMI
ID, and security group as needed):

``` hcl
provider "aws" {
  region = "eu-north-1" # Change to your preferred AWS region
}

# Generate a new key pair locally
resource "tls_private_key" "my_keypair" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Save the private key locally so you can SSH into the instance
resource "local_file" "private_key_pem" {
  content  = tls_private_key.my_keypair.private_key_pem
  filename = "${path.module}/my_keypair-key.pem"
  file_permission = "0400"
}

# Upload the public key to AWS as a Key Pair
resource "aws_key_pair" "my_keypair" {
  key_name   = "my-keypair"
  public_key = tls_private_key.my_keypair.public_key_openssh
}

# Security Group to allow HTTP (port 80)
resource "aws_security_group" "web_sg" {
  name        = "web-sg"
  description = "Allow HTTP inbound traffic"

  ingress {
    description = "Allow HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
  description = "Allow SSH"
  from_port   = 22
  to_port     = 22
  protocol    = "tcp"
  cidr_blocks = ["0.0.0.0/0"]
 }


  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# EC2 Instance
resource "aws_instance" "my_instance" {
  ami           = "ami-0a716d3f3b16d290c"
  instance_type = "t3.micro"
  key_name      = aws_key_pair.my_keypair.key_name
  subnet_id     = "subnet-0ef18ea433b5fcf42"
  associate_public_ip_address = true   # 👈 Force assign public IP

  vpc_security_group_ids = [aws_security_group.web_sg.id]

  user_data = <<-EOF
              #!/bin/bash
                sudo apt-get update -y
                sudo apt-get install -y apache2
                sudo systemctl start apache2
                sudo systemctl enable apache2
                echo "<h1>Hello World from $(hostname -f)</h1>" > /var/www/html/index.html
                EOF
  tags = {
    Name = "Terraform-EC2-Web"
  }
}

# Output the EC2 instance public IP
output "public_ip" {
  description = "Public IP of the EC2 instance"
  value       = aws_instance.my_instance.public_ip
}

```

### Step 4: Initialize Terraform

Run the following command to initialize your Terraform project:

``` bash
terraform init
```

### Step 5: Apply the Configuration

Deploy the EC2 instance with:

``` bash
terraform apply
```

Confirm with **`yes`** when prompted.

------------------------------------------------------------------------

## 📌 Task 2: User Data Script Execution

The **user data** script in the configuration above ensures that Apache
HTTP server is installed and started automatically.

**What it does:**\
- Updates all packages\
- Installs Apache (`httpd`)\
- Starts and enables Apache service\
- Creates a sample `index.html` page with **Hello World** message

If you update the script, re-apply your Terraform configuration:

``` bash
terraform apply
```

------------------------------------------------------------------------

## 📌 Task 3: Accessing the Web Server

1.  After Terraform finishes, it will output the **public IP address**
    of your EC2 instance. Example:

    ``` bash
    Apply complete! Resources: 2 added, 0 changed, 0 destroyed.
    Outputs:
    public_ip = "3.91.120.45"
    ```

2.  Open a web browser and enter the IP address:

        http://<your-public-ip>

3.  You should see a page displaying:

        Hello World from <EC2-hostname>

------------------------------------------------------------------------

## 📝 Challenges  

1. Inconsistent dependency lock file  

![Inconsistency error](./images/keypair_error.png)  

**How to fix**  
Run `terraform init -upgrade` to update the locked dependency selections to match a changed configuration.  

2. Subnet not found  

![Subnet error](./images/subnet_error.png)  

**How to fix**  
manually enter the subnet_id, eg:  
`subnet_id     = "subnet-0ef18ea433b5fcf42"`  

3. EC2 instance has a public IP and the security group allows HTTP (port 80) but webpage is not openning in the browser.  

This could be due to a number of things:  
i. Apache not installed or not running  
ii. Using the wrong AMI  
iii. Firewall inside instance (iptables)

![Webpage_unreachable](./images/webpage_unreachable.png)  
![user data](./images/sudoless_userdata.png)  
![OS](./images/os_error.png)  

**How to fix**  

If yum is missing, then the AMI launched is not Amazon Linux 2 — it’s likely Ubuntu (or a Debian-based distro). On Ubuntu, the package manager is apt, not yum.  
To fix this, Update your user_data script to use apt:  

![Correct user data](./images/correct_userdata.png)

![webpage](./images/web_page.png)  
![Hello webpage](./images/helloworld_page.png) 


## 📝 Instructions Recap

-   **Create project directory** →
    `mkdir terraform-ec2-keypair && cd terraform-ec2-keypair`\
-   **Create `main.tf`** → add Terraform code\
-   **Initialize project** → `terraform init`\
-   **Apply config** → `terraform apply`\
-   **Access web server** → visit instance public IP

------------------------------------------------------------------------

## 📖 Documentation

During this project, you should **record observations** such as:\
- ✅ Successful EC2 creation\
- 🔑 Key pair generation and download\
- 🌐 Security group rules applied (port 80 open)\
- 🌍 Web server reachable on public IP

**Challenges you may face:**\
- Incorrect AMI ID for region\
- Wrong security group ID\
- Missing or incorrect SSH key path\
- Outbound rules blocking package installation

------------------------------------------------------------------------

✨ Congratulations! You've successfully deployed and tested an EC2
instance with Apache using **Terraform**.
