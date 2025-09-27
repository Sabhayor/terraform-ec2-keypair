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
