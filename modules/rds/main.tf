# modules/rds/main.tf

data "aws_db_subnet_group" "main" {
  name = "wordpress-db-subnet-group"
}

resource "aws_db_instance" "wordpress" {
  identifier           = "wordpress-db-exam" # Changed to avoid collision if one exists
  allocated_storage    = 20
  storage_type         = "gp2"
  engine              = "mariadb"
  engine_version       = "10.6"
  instance_class       = "db.t3.micro"
  db_name              = var.db_name
  username             = var.db_username
  password             = var.db_password
  db_subnet_group_name = data.aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.db_sg_id]
  skip_final_snapshot  = true
  multi_az             = true

  tags = {
    Name = "wordpress-db"
  }
}
