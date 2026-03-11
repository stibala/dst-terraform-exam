# modules/networking/main.tf

data "aws_vpc" "selected" {
  id = "vpc-0eaa3d511d8cfa9b2"
}

data "aws_subnets" "public" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.selected.id]
  }
  filter {
    name   = "tag:Name"
    values = ["public-subnet-*"]
  }
}

data "aws_security_group" "web_sg" {
  vpc_id = data.aws_vpc.selected.id
  filter {
    name   = "tag:Name"
    values = ["wordpress-sg"]
  }
}

# Add a rule to web_sg to allow SSH if it's not there
resource "aws_security_group_rule" "allow_ssh" {
  type              = "ingress"
  from_port         = 22
  to_port           = 22
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = data.aws_security_group.web_sg.id
}

# Note: Egress rules already exist on the web security group, so we don't need to add them

# Create a new DB security group since none exist with 3306
resource "aws_security_group" "db_sg" {
  name        = "wordpress-db-sg-exam"
  description = "Security group for RDS instance (exam)"
  vpc_id      = data.aws_vpc.selected.id

  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [data.aws_security_group.web_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "wordpress-db-sg-exam"
  }
}
