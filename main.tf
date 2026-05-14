provider "aws" {
  region = "us-east-1"
}

resource "aws_security_group" "poam_sg" {
  name = "poam-security-group"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["97.151.155.104/32"]
  }

  ingress {
    from_port   = 8501
    to_port     = 8501
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "poam_server" {
  ami                    = "ami-0c02fb55956c7d316"
  instance_type          = "t3.micro"
  key_name               = "pem-key"
  vpc_security_group_ids = [aws_security_group.poam_sg.id]

  user_data = <<-EOF
#!/bin/bash
set -eux

exec > /var/log/poam-user-data.log 2>&1

dnf update -y || yum update -y

dnf install -y docker || yum install -y docker

systemctl enable docker
systemctl start docker

sleep 10

docker --version

docker pull umonene/poam-ai-assistant:latest

docker rm -f poam-ai-assistant || true

docker run -d \
  --name poam-ai-assistant \
  --restart always \
  -p 8501:8501 \
  umonene/poam-ai-assistant:latest
EOF

  tags = {
    Name = "POAM-AI-Server"
  }
}

output "poam_public_ip" {
  value = aws_instance.poam_server.public_ip
}

output "poam_app_url" {
  value = "http://${aws_instance.poam_server.public_ip}:8501"
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/pem-key.pem ec2-user@${aws_instance.poam_server.public_ip}"
}
